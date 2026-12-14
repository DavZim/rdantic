#' Validate a set of named fields.
#' @noRd
#' @examples
#' rdantic:::.check_fields(list(x = int[1]), list(x = 1), "", "ignore", "rec")
#' rdantic:::.check_fields(list(x = int[1]), list(), "", "ignore", "rec")
.check_fields <- function(fields, args, path, extra, label) {
  if (length(args) && (is.null(names(args)) || any(!nzchar(names(args)))))
    return(.bad(path, label, "unnamed values"))
  probs <- list()
  vals <- list()
  if (identical(extra, "forbid"))
    for (e in setdiff(names(args), names(fields)))
      probs <- c(
        probs,
        unclass(.bad(
          paste0(path, "$", e),
          "<no such field>",
          .got(args[[e]]),
          .did_you_mean(e, names(fields))
        ))
      )
  for (n in names(fields)) {
    t <- .spec(fields[[n]])
    p <- paste0(path, "$", n)
    supplied <- n %in% names(args)
    x <- if (supplied) args[[n]] else if (isTRUE(t$has_default)) t$default else
      NULL
    r <- t$validate(x, p)
    if (!.is_bad(r)) vals[n] <- list(r) else if (
      !supplied && !isTRUE(t$has_default)
    )
      probs <- c(probs, unclass(.bad(p, t$name, "<missing>"))) else
      probs <- c(probs, unclass(r))
  }
  if (length(probs)) .fail(probs) else vals[names(fields)]
}

#' Find fields that must be supplied.
#' @noRd
#' @examples
#' fields <- list(a = int[1], b = int[1] | NULL, c = chr %default% "x")
#' rdantic:::.required_fields(fields)
.required_fields <- function(fields)
  names(fields)[vapply(
    fields,
    function(f) {
      s <- .spec(f)
      if (isTRUE(s$has_default)) return(FALSE)
      tryCatch(.is_bad(s$validate(NULL, "")), error = function(e) TRUE)
    },
    NA
  )]

#' Create a list type
#'
#' Use `list_of(T)` for an array of values.
#' Use named arguments for a fixed set of keys.
#'
#' @param ... One element type, or named keys with their types.
#' @param .extra Whether undeclared keys are ignored (default) or rejected.
#'   Use `"forbid"` to get an error that names the unknown key.
#' @return A type.
#' @export
#' @seealso [map_of()] for arbitrary keys, [frame()] for data frames,
#'   [struct()] for records.
#' @examples
#' # unnamed list, all elements the same type
#' tags <- list_of(chr[1])
#' tags(list("a", "b"))
#' try(tags(list("a", 2)))
#' try(tags(list("a", c("a", "b"))))
#'
#' # fixed keys
#' limits <- list_of(cpu = int[1], mem = int[1])
#' limits(list(cpu = 4, mem = 16))
#' try(limits(list(cpu = 4)))
#' try(limits(list(cpu = 4, mem = "lots")))
#'
#' # undeclared keys are dropped, or rejected with .extra = "forbid"
#' limits(list(cpu = 4, mem = 16, gpu = 10000))
#' strict <- list_of(cpu = int[1], mem = int[1], .extra = "forbid")
#' try(strict(list(cpu = 4, mem = 16, gpu = 10000)))
#'
#' # a typo is dropped, so the real key is reported as missing
#' try(limits(list(cpu = 4, memm = 16)))
#' try(strict(list(cpu = 4, memm = 16)))
#'
#' # fixed keys versus map_of(): any keys, or exactly the declared ones
#' more <- list(cpu = 4, mem = 16, gpu = 1)
#' map_of(int[1])(more)
#' limits(more)
#' try(limits(list(cpu = 4)))
#' map_of(int[1])(list())
list_of <- function(..., .extra = c("ignore", "forbid")) {
  .extra <- match.arg(.extra)
  args <- list(...)
  nms <- names(args)
  if (!length(args)) stop("list_of() needs an element type or named keys")
  if (is.null(nms) || !any(nzchar(nms))) {
    if (length(args) != 1)
      stop("list_of(T) takes one element type; name them to fix the key set")
    return(.list_of_any(as_type(args[[1]], parent.frame())))
  }
  if (!all(nzchar(nms)))
    stop("list_of() takes one element type or named keys, not both")
  .list_of_keys(lapply(args, as_type, env = parent.frame()), .extra)
}

#' Build an array type from an element type.
#' @noRd
#' @examples
#' rdantic:::.list_of_any(int[1])(list(1, 2))
.list_of_any <- function(t) {
  name <- sprintf("list_of(%s)", .spec(t)$name)
  new_type(
    name,
    validate = function(x, path) {
      if (!is.list(x) || is.data.frame(x) || inherits(x, "typed_instance"))
        return(.bad(path, name, .got(x)))
      if (!is.null(names(x)) && any(nzchar(names(x))))
        return(.bad(path, name, .got(x), "a named list is map_of(), not list_of()"))
      validate <- .spec(t)$validate
      out <- vector("list", length(x))
      probs <- list()
      for (i in seq_along(x)) {
        r <- validate(x[[i]], sprintf("%s[[%d]]", path, i))
        if (.is_bad(r)) probs <- c(probs, unclass(r)) else out[i] <- list(r)
      }
      if (length(probs)) .fail(probs) else out
    },
    schema = function() list(type = "array", items = .spec(t)$schema()),
    elt = t
  )
}

#' Create a map type
#'
#' Accepts a named list with arbitrary keys.
#' Each value is validated against `t`.
#'
#' @param t The value type.
#' @return A type.
#' @export
#' @seealso [list_of()] for arrays or fixed keys.
#' @examples
#' # map_of() versus list_of(cpu = T, mem = T): any keys, or declared ones
#' more <- list(cpu = 4, mem = 16, gpu = 1)
#' map_of(int[1])(more)
#' list_of(cpu = int[1], mem = int[1])(more)
#' try(list_of(cpu = int[1], mem = int[1])(list(cpu = 4)))
#' map_of(int[1])(list())
#'
#' # any keys, one value type
#' budget <- map_of(int[1])
#' budget(list(cpu = 4, mem = 16))
#' try(budget(list(cpu = 4, 16)))
#' try(budget(list(cpu = 4, mem = "lots")))
#'
#' # any number of keys, including none
#' budget(list(cpu = 4, mem = 16, disk = 100, gpu = 1))
#' budget(list())
#'
#' # every bad value is reported
#' try(budget(list(cpu = "a", mem = "b")))
#'
#' # the input must be a list
#' try(budget(c(cpu = 4, mem = 16)))
#' try(budget(NULL))
#'
#' # the value type can have a rule, or be a map itself
#' positive <- map_of(int[1][. > 0])
#' positive(list(cpu = 4, mem = 16))
#' try(positive(list(cpu = 4, mem = 0)))
#'
#' nested <- map_of(map_of(int[1]))
#' nested(list(a = list(x = 1), b = list(y = 2)))
#' try(nested(list(a = list(x = "no"))))
map_of <- function(t) .map_of_any(as_type(t, parent.frame()))

#' Build a map type from a value type.
#' @noRd
#' @examples
#' rdantic:::.map_of_any(int[1])(list(a = 1, b = 2))
.map_of_any <- function(t) {
  name <- sprintf("map_of(%s)", .spec(t)$name)
  new_type(
    name,
    validate = function(x, path) {
      if (!is.list(x) || is.data.frame(x) || inherits(x, "typed_instance"))
        return(.bad(path, name, .got(x)))
      if (length(x) && (is.null(names(x)) || any(!nzchar(names(x)))))
        return(.bad(path, name, .got(x), "every key must be named"))
      validate <- .spec(t)$validate
      out <- vector("list", length(x))
      names(out) <- if (length(x)) names(x) else character()
      probs <- list()
      for (i in seq_along(x)) {
        r <- validate(x[[i]], paste0(path, "$", names(x)[i]))
        if (.is_bad(r)) probs <- c(probs, unclass(r)) else out[i] <- list(r)
      }
      if (length(probs)) .fail(probs) else out
    },
    schema = function()
      list(type = "object", additionalProperties = .spec(t)$schema()),
    elt = t
  )
}

#' Build a type for a fixed set of named fields.
#' @noRd
#' @examples
#' rdantic:::.list_of_keys(list(a = int[1]), "forbid")(list(a = 1))
.list_of_keys <- function(keys, extra) {
  name <- sprintf("list_of(%s)", paste(names(keys), collapse = ", "))
  new_type(
    name,
    validate = function(x, path) {
      if (!is.list(x) || is.data.frame(x) || inherits(x, "typed_instance"))
        return(.bad(path, name, .got(x)))
      .check_fields(keys, x, path, extra, name)
    },
    schema = function()
      list(
        type = "object",
        properties = lapply(keys, function(k) .spec(k)$schema()),
        required = as.list(.required_fields(keys)),
        additionalProperties = !identical(extra, "forbid")
      ),
    keys = keys
  )
}

#' Create a data frame type
#'
#' Validates each declared column as a vector. When parsing JSON, an array of
#' objects is converted to a data frame.
#'
#' @param ... Named columns and their types.
#' @param .extra Whether undeclared columns are ignored or rejected.
#' @return A type.
#' @export
#' @seealso [list_of()]
#' @examples
#' # data.frame with typed columns
#' roster <- frame(id = int, name = chr)
#' roster(data.frame(id = 1, name = "Ada"))
#' try(roster(data.frame(id = 1)))
#' try(roster(data.frame(id = 1, name = 2)))
#'
#' # whole numbers become integers, column order does not matter
#' str(roster(data.frame(name = "Ada", id = 1)))
#'
#' # empty data.frames are valid, every bad column is reported
#' roster(data.frame(id = integer(), name = character()))
#' try(roster(data.frame(id = "a", name = 2)))
#'
#' # the input must be a data.frame
#' try(roster(list(id = 1, name = "Ada")))
#'
#' # columns can have rules
#' ids <- frame(id = int[. > 0], name = chr)
#' try(ids(data.frame(id = c(1, 0), name = c("Ada", "Bob"))))
#'
#' # JSON rows become a data.frame
#' from_json(roster, '[{"id": 1, "name": "Ada"}]')
#' try(from_json(roster, '[{"id": 1}]'))
#'
#' # undeclared columns are kept, or rejected with .extra = "forbid"
#' extra <- data.frame(id = 1, name = "Ada", job = "Engineer")
#' roster(extra)
#' strict <- frame(id = int, name = chr, .extra = "forbid")
#' try(strict(extra))
#'
#' # a rule on the whole frame can compare columns
#' pay <- frame(gross = num, net = num)[all(.$net <= .$gross)]
#' pay(data.frame(gross = 100, net = 80))
#' try(pay(data.frame(gross = c(100, 50), net = c(80, 90))))
frame <- function(..., .extra = c("ignore", "forbid")) {
  .extra <- match.arg(.extra)
  cols <- lapply(list(...), as_type)
  if (!length(cols) || is.null(names(cols)) || any(!nzchar(names(cols))))
    stop("frame() needs named columns: frame(id = int, ...)")
  name <- sprintf("frame(%s)", paste(names(cols), collapse = ", "))
  cell_schema <- function(s) {
    if (identical(s$type, "array")) return(s$items)
    if (!is.null(s$anyOf)) s$anyOf <- lapply(s$anyOf, cell_schema)
    s
  }
  new_type(
    name,
    validate = function(x, path) {
      if (.ctx$parsing && is.list(x) && !is.data.frame(x)) {
        x <- .rows_to_df(x, cols, path, name, .extra)
        if (.is_bad(x)) return(x)
      }
      if (!is.data.frame(x)) return(.bad(path, name, .got(x)))
      probs <- list()
      if (identical(.extra, "forbid"))
        for (e in setdiff(names(x), names(cols)))
          probs <- c(
            probs,
            unclass(.bad(
              paste0(path, "$", e),
              "<no such column>",
              .got(x[[e]])
            ))
          )
      n <- nrow(x)
      for (col in names(cols)) {
        p <- paste0(path, "$", col)
        expected <- .spec(cols[[col]])$name
        if (!col %in% names(x)) {
          probs <- c(
            probs,
            unclass(.bad(
              p,
              expected,
              "<missing column>",
              .did_you_mean(col, names(x))
            ))
          )
          next
        }
        r <- .spec(cols[[col]])$validate(x[[col]], p)
        if (.is_bad(r)) {
          probs <- c(probs, unclass(r))
        } else if (length(r) != n) {
          probs <- c(
            probs,
            unclass(.bad(
              p,
              expected,
              sprintf("%d value%s for %d rows", length(r), if (length(r) == 1)
                "" else "s", n)
            ))
          )
        } else {
          x[[col]] <- r
        }
      }
      if (length(probs)) .fail(probs) else x
    },
    schema = function()
      list(
        type = "array",
        items = list(
          type = "object",
          # a row cell is one scalar value, not the whole column's vector shape
          properties = lapply(cols, function(c) cell_schema(.spec(c)$schema()))
        )
      )
  )
}

#' Convert row records to a data frame.
#' @noRd
#' @examples
#' rows <- list(list(a = 1), list(a = 2))
#' rdantic:::.rows_to_df(rows, list(a = int), "", "frame(a)", "ignore")
.rows_to_df <- function(rows, cols, path, name, extra) {
  if (!length(rows))
    return(structure(
      lapply(cols, function(t) {
        e <- .spec(t)$empty
        if (is.null(e)) logical() else e
      }),
      class = "data.frame",
      row.names = integer()
    ))
  if (!all(vapply(rows, function(r) is.list(r) && !is.null(names(r)), NA)))
    return(.bad(path, name, .got(rows)))
  probs <- list()
  if (identical(extra, "forbid"))
    for (e in setdiff(unique(unlist(lapply(rows, names))), names(cols)))
      probs <- c(
        probs,
        unclass(.bad(paste0(path, "$", e), "<no such column>", "<present in JSON>"))
      )
  out <- lapply(stats::setNames(nm = names(cols)), function(col) {
    miss <- which(!vapply(rows, function(r) col %in% names(r), NA))
    if (length(miss)) {
      probs <<- c(
        probs,
        unclass(.bad(
          paste0(path, "$", col),
          .spec(cols[[col]])$name,
          sprintf(
            "<missing in row%s %s>",
            if (length(miss) == 1) "" else "s",
            paste(utils::head(miss, 5), collapse = ", ")
          )
        ))
      )
      return(logical())
    }
    vals <- lapply(rows, function(r) r[[col]])
    if (all(lengths(vals) == 1) && all(vapply(vals, is.atomic, NA)))
      unlist(vals) else vals
  })
  if (length(probs)) return(.fail(probs))
  structure(out, class = "data.frame", row.names = seq_along(rows))
}
