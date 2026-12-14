#' Set a type's length or add a constraint
#'
#' Use `T[n]` for exactly `n` values and `T[expr]` for a predicate on `.`.
#'
#' @param x A type.
#' @param i A length or an expression using `.`.
#' @return A type.
#' @export
#' @examples
#' int[1](3)
#' try(int[1](c(3, 4)))
#' num[. > 0](c(1, 2))
#' try(num[. > 0](c(1, -2)))
#'
#' # `.` is the whole vector, so length(.) limits the length to a range
#' num[length(.) <= 3](c(1, 2))
#' try(num[length(.) <= 3](1:4))
#'
#' # conditions combine with & and |, and must hold for every element
#' num[. > 0 & . < 10](c(1, 9))
#' try(num[. > 0 & . < 10](c(1, 11)))
#'
#' # | accepts values that meet either condition
#' num[. < 0 | . > 10](c(-1, 11))
#' try(num[. < 0 | . > 10](c(-1, 5)))
#'
#' # chain a length and a rule, in any order
#' num[2][.^2 < 20](c(1, 4))
#' try(num[2][.^2 < 20](c(1, 5)))
#' try(num[2][.^2 < 20](1))
`[.type` <- function(x, i) {
  e <- substitute(i)
  if (!("." %in% all.names(e))) .sized(x, eval(e, parent.frame())) else
    .refined(x, e, parent.frame())
}

#' Set the required length of a type.
#' @noRd
#' @examples
#' rdantic:::.sized(int, 2)(c(1, 2))
.sized <- function(t, n) {
  s <- .spec(t)
  name <- sprintf("%s[%d]", s$name, n)
  new_type(
    name,
    validate = function(x, path) {
      r <- s$validate(x, path)
      if (.is_bad(r)) return(.relabel(r, path, name))
      if (length(r) != n)
        return(.bad(
          path,
          name,
          .got(x),
          sprintf("length is %d, not %d", length(r), n)
        ))
      r
    },
    schema = function() {
      inner <- s$schema()
      if (n == 1 && identical(inner$type, "array")) inner$items else
        c(inner, list(minItems = n, maxItems = n))
    },
    scalar = n == 1,
    empty = s$empty
  )
}

#' Restrict a type with a predicate.
#' @noRd
#' @examples
#' rdantic:::.refined(int, quote(. > 0), environment())(c(1, 2))
.refined <- function(t, expr, env) {
  s <- .spec(t)
  name <- sprintf("%s[%s]", s$name, deparse1(expr))
  new_type(
    name,
    validate = function(x, path) {
      r <- s$validate(x, path)
      if (.is_bad(r)) return(.relabel(r, path, name))
      hit <- eval(expr, list(. = r), env)
      if (!is.logical(hit) || !isTRUE(all(hit)))
        return(.bad(path, name, .got(if (.is_record(r)) r else x), .refine_hint(hit, r, expr, env)))
      r
    },
    schema = function() .add_rule_note(s$schema(), deparse1(expr)),
    scalar = isTRUE(s$scalar),
    empty = s$empty
  )
}

#' Add a rule to a schema's description, merging with earlier rule notes.
#' A description written with `desc()` is kept as it is.
#' @noRd
#' @examples
#' rdantic:::.add_rule_note(list(type = "integer"), ". > 0")
#' rdantic:::.add_rule_note(
#'   list(type = "integer", description = "satisfies . > 0"),
#'   ". < 130"
#' )
.add_rule_note <- function(schema, rule) {
  old <- schema$description
  if (is.null(old)) {
    schema$description <- paste("satisfies", rule)
  } else if (startsWith(old, "satisfies ")) {
    schema$description <- paste(old, "and", rule)
  }
  schema
}

#' Is this a struct instance or an S7 object?
#' @noRd
#' @examples
#' rdantic:::.is_record(1)
.is_record <- function(x) {
  is.data.frame(x) || inherits(x, "typed_instance") || .is_s7_object(x)
}

#' For a rule `all(cond)` on a data frame, name the rows where `cond` fails.
#' @noRd
#' @examples
#' rdantic:::.failing_rows(data.frame(a = 1:3), quote(all(.$a < 3)), environment())
.failing_rows <- function(value, expr, env) {
  if (!is.data.frame(value)) return(NULL)
  if (!is.call(expr) || !identical(expr[[1]], quote(all)) || length(expr) != 2)
    return(NULL)
  cond <- tryCatch(eval(expr[[2]], list(. = value), env), error = function(e) NULL)
  if (!is.logical(cond) || length(cond) != nrow(value)) return(NULL)
  bad <- which(!cond | is.na(cond))
  if (!length(bad)) return(NULL)
  sprintf(
    "`%s` fails at row%s %s",
    deparse1(expr[[2]]),
    if (length(bad) == 1) "" else "s",
    paste(c(as.character(utils::head(bad, 5)), if (length(bad) > 5) "..."), collapse = ", ")
  )
}

#' Find which values failed a predicate.
#' @noRd
#' @examples
#' rdantic:::.refine_hint(c(TRUE, FALSE, FALSE), c(1, -2, -3))
.refine_hint <- function(hit, value, expr = NULL, env = parent.frame()) {
  if (!is.logical(hit)) return("the predicate did not return TRUE/FALSE")
  if (.is_record(value) && length(hit) == 1 && !is.null(expr)) {
    rows <- .failing_rows(value, expr, env)
    if (!is.null(rows)) return(rows)
    return(sprintf("`%s` is %s", deparse1(expr), format(hit)))
  }
  if (length(hit) != length(value) || length(value) < 2) return(NULL)
  bad <- which(!hit | is.na(hit))
  sprintf(
    "fails at element%s %s",
    if (length(bad) == 1) "" else "s",
    paste(
      c(as.character(utils::head(bad, 5)), if (length(bad) > 5) "..."),
      collapse = ", "
    )
  )
}

#' Combine two types
#'
#' `A | B` accepts values matching either type.
#' Use `T | NULL` for nullable values.
#'
#' @param e1,e2 Types or values accepted by [as_type()].
#' @return A type.
#' @export
#' @examples
#' either <- int[1] | chr[1]
#' either("seven")
#' try(either(TRUE))
#' (int[1] | NULL)(NULL)
Ops.type <- function(e1, e2) {
  if (.Generic != "|")
    stop("operator `", .Generic, "` is not defined for types")
  .union(as_type(e1), as_type(e2))
}

#' Get the members of a union type.
#' @noRd
#' @examples
#' length(rdantic:::.members(int | chr | NULL))
.members <- function(t) {
  m <- .spec(t)$members
  if (is.null(m)) list(t) else m
}

#' Combine two types into a union.
#' @noRd
#' @examples
#' rdantic:::.union(int, chr)
.union <- function(a, b) {
  members <- c(.members(a), .members(b))
  name <- paste(
    vapply(members, function(m) .spec(m)$name, ""),
    collapse = " | "
  )
  specs <- lapply(members, .spec)
  with_default <- Filter(function(s) isTRUE(s$has_default), specs)
  extras <- if (length(with_default))
    list(default = with_default[[1]]$default, has_default = TRUE) else list()
  non_null <- Filter(function(s) s$name != "NULL", specs)
  scalar <- length(non_null) > 0 &&
    all(vapply(non_null, function(s) isTRUE(s$scalar), NA))
  do.call(
    new_type,
    c(
      list(
        name,
        validate = function(x, path) {
          nested <- NULL
          hints <- character()
          for (m in members) {
            r <- .spec(m)$validate(x, path)
            if (!.is_bad(r)) return(r)
            hints <- c(hints, .hints_of(r))
            # remember the first member that got *inside* the value (e.g. a struct
            # parsing a list) so its precise problems are reported instead of
            # a generic "expected A | B"
            if (
              is.null(nested) &&
                any(vapply(
                  unclass(r),
                  function(p) !identical(p$path, path),
                  NA
                ))
            )
              nested <- r
          }
          if (!is.null(nested)) return(nested)
          hints <- unique(hints)
          .bad(path, name, .got(x), if (length(hints) == 1) hints)
        },
        schema = function() {
          member_schemas <- lapply(members, function(m) .spec(m)$schema())
          # a union of bare scalar types (e.g. T | NULL) reads as one "type" array;
          # anything with structure (items, properties, enum, $ref, ...) needs anyOf
          simple <- vapply(
            member_schemas,
            function(s) identical(names(s), "type") && is.character(s$type) &&
              length(s$type) == 1,
            NA
          )
          if (all(simple))
            list(type = vapply(member_schemas, `[[`, "", "type")) else
            list(anyOf = member_schemas)
        },
        members = members,
        scalar = scalar
      ),
      extras
    )
  )
}

#' Collect hints from validation problems.
#' @noRd
#' @examples
#' p <- rdantic:::.bad("", "int", "num[1] 1.5", "not a whole number")
#' rdantic:::.hints_of(p)
.hints_of <- function(r)
  unlist(
    lapply(unclass(r), function(p) p$hint),
    use.names = FALSE
  )

#' Make a type optional
#'
#' Shorthand for `T | NULL`; a string can name a struct.
#'
#' @param t A type or struct name.
#' @return A type.
#' @export
#' @examples
#' opt(int[1])(NULL)
#' opt(int[1])(3)
opt <- function(t) as_type(t, parent.frame()) | NULL

#' Reject missing values
#'
#' `no_na(T)` accepts values of type `T` only when none are `NA`.
#'
#' @param t A type or value accepted by [as_type()].
#' @return A type.
#' @export
#' @examples
#' no_na(num)(c(1, 2))
#' try(no_na(num)(c(1, NA)))
no_na <- function(t) {
  t <- as_type(t)
  s <- .spec(t)
  name <- sprintf("no_na(%s)", s$name)
  new_type(
    name,
    validate = function(x, path) {
      r <- s$validate(x, path)
      if (.is_bad(r)) return(.relabel(r, path, name))
      if (anyNA(r)) return(.bad(path, name, .got(x), "contains NA"))
      r
    },
    schema = s$schema,
    scalar = isTRUE(s$scalar),
    empty = s$empty
  )
}

#' Accept one of several literal values
#'
#' Values must match both the value and its type.
#'
#' @param ... Allowed values.
#' @return A type.
#' @export
#' @seealso [fct()] for a factor result.
#' @examples
#' role <- one_of("admin", "user")
#' role("admin")
#' try(role("root"))
#' try(one_of("1", "2")(1))
one_of <- function(...) {
  vals <- c(...)
  name <- paste0(
    "one_of(",
    paste(vapply(vals, deparse1, ""), collapse = ", "),
    ")"
  )
  new_type(
    name,
    validate = function(x, path) {
      y <- if (is.factor(x)) as.character(x) else x
      if (length(y) == 1 && is.atomic(y)) {
        hit <- which(vapply(
          seq_along(vals),
          function(k) .same_value(y, vals[k]),
          NA
        ))
        if (length(hit)) return(vals[hit[1]])
      }
      .bad(
        path,
        name,
        .got(x),
        if (length(y) == 1 && is.atomic(y) && !.comparable(y, vals))
          "the literals have a different type"
      )
    },
    schema = function() list(enum = as.list(vals)),
    scalar = TRUE,
    empty = vals[0]
  )
}

#' Check whether two values can be compared without coercion.
#' @noRd
#' @examples
#' rdantic:::.comparable(1, 2)
#' rdantic:::.comparable(1, "2")
.comparable <- function(x, v)
  is.character(x) == is.character(v) && is.logical(x) == is.logical(v)

#' Compare values without coercion.
#' @noRd
#' @examples
#' rdantic:::.same_value(1, 1)
#' rdantic:::.same_value(1, "1")
.same_value <- function(x, v) .comparable(x, v) && isTRUE(x == v)

#' Set a type's default value
#'
#' The default is validated when assigned.
#' It is used when a field or argument is omitted.
#'
#' @param t A type or value accepted by [as_type()].
#' @param value Default value.
#' @return A type carrying the default.
#' @export
#' @examples
#' role <- one_of("admin", "user") %default% "user"
#' role
#' try(int[1] %default% "three")
`%default%` <- function(t, value) {
  t <- as_type(t)
  s <- .spec(t)
  s["default"] <- list(parse_as(t, value))
  s$has_default <- TRUE
  .rebuild(s)
}

#' Add a JSON Schema description
#'
#' Sets the type's `description` field in [schema()]. Apply it after other type
#' wrappers.
#' `desc()` (or `%doc%`) describes a single type, e.g. one field of a struct.
#' To describe the fields of an existing struct all at once, use [describe()].
#' When a struct is handed to an LLM, e.g. with [to_ellmer_type()], the
#' descriptions tell the model what to put in each field.
#'
#' @param t A type or value accepted by [as_type()].
#' @param description One string.
#' @return A type carrying the description.
#' @export
#' @seealso [describe()] to describe several fields of a struct at once.
#' @examples
#' # operator form
#' age <- int[1][. > 0] %doc% "Age in years."
#' schema(age)$description
#'
#' # function form, same result
#' age <- desc(int[1][. > 0], "Age in years.")
#' schema(age)$description
#'
#' # the description appears in the schema of a struct field
#' Person <- struct(
#'   "Person",
#'   age = desc(
#'     int[1],
#'     paste(
#'       "Age in years.",
#'       "This is especially useful for long descriptions."
#'     )
#'   )
#' )
#' schema(Person)$properties$age$description
desc <- function(t, description) {
  t <- as_type(t)
  description <- .description(description)
  s <- .spec(t)
  inner_schema <- s$schema
  s$schema <- function() utils::modifyList(inner_schema(), list(description = description))
  .rebuild(s)
}

#' @rdname desc
#' @export
`%doc%` <- function(t, description) desc(t, description)

# Normalize a schema description.
.description <- function(description) {
  if (!is.character(description) || length(description) != 1 || is.na(description))
    stop("a description must be a single string")
  lines <- strsplit(description, "\\r?\\n", perl = TRUE)[[1]]
  while (length(lines) && !nzchar(trimws(lines[[1]]))) lines <- lines[-1]
  while (length(lines) && !nzchar(trimws(lines[[length(lines)]]))) lines <- lines[-length(lines)]
  if (!length(lines)) return("")
  nonblank <- nzchar(trimws(lines))
  indents <- nchar(sub("^([ \\t]*).*", "\\1", lines[nonblank]))
  indent <- if (length(indents)) min(indents) else 0L
  if (indent) lines <- substring(lines, indent + 1L)
  paste(lines, collapse = "\n")
}
