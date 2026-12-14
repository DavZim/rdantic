# Struct constructors registered for ref().
.registry <- new.env(parent = emptyenv())

#' Build a signature string for a struct spec.
#' @noRd
#' @examples
#' rdantic:::.sig(rdantic:::.spec(struct("SigDemo", x = int[1])))
.sig <- function(spec)
  paste0(
    spec$name,
    "(",
    paste(
      names(spec$fields),
      vapply(spec$fields, function(f) .spec(f)$name, ""),
      sep = ": ",
      collapse = ", "
    ),
    ") ",
    spec$extra
  )

#' Refer to a struct by name
#'
#' Use a name to refer to a struct defined later or to itself. It resolves on
#' first use, then keeps that definition.
#'
#' @param name The struct name.
#' @return A type.
#' @export
#' @seealso [opt()] for the nullable form, `ref(name) | NULL`.
#' @examples
#' # a struct that contains itself: the name "Node" is not defined yet
#' # while the struct is being defined, so ref() looks it up later
#' Node <- struct("Node", value = int[1], next_ = opt("Node"))
#'
#' # nested lists are parsed into nested Nodes
#' n <- Node(value = 1, next_ = list(value = 2, next_ = list(value = 3)))
#' class(n$next_)
#' n$next_$next_$value
#'
#' # the check reaches every level, the path shows where it failed
#' try(Node(value = 1, next_ = list(value = 2, next_ = list(value = "x"))))
#'
#' # ref() on its own is a type that points to a struct by name
#' ref("Node")(list(value = 5))
#' try(ref("Node")(list(value = "a")))
#'
#' # lists of the same struct, e.g. a tree
#' Tree <- struct("Tree", label = chr[1], kids = list_of(ref("Tree")))
#' tree <- Tree(
#'   label = "root",
#'   kids = list(
#'     list(label = "a", kids = list()),
#'     list(label = "b", kids = list())
#'   )
#' )
#' length(tree$kids)
#' try(Tree(label = "root", kids = list(list(label = 1, kids = list()))))
#'
#' # the name must exist when the type is first used
#' try(parse_as(ref("Unknown"), list()))
ref <- function(name) {
  cached <- NULL
  new_type(
    name,
    validate = function(x, path) {
      if (is.null(cached)) {
        m <- get0(name, envir = .registry, inherits = FALSE)
        if (is.null(m))
          .abort_msg(sprintf(
            'unknown struct `%s`: define it with struct("%s", ...) before validating',
            name,
            name
          ))
        cached <<- m
      }
      .spec(cached)$validate(x, path)
    },
    schema = function() list("$ref" = paste0("#/$defs/", name))
  )
}

#' Define a struct type
#'
#' A struct is a type and a constructor. Its instances are named lists, and a
#' plain list can be parsed into one.
#'
#' @param .name A single name for the struct.
#' @param ... Named fields and their types.
#' @param .description The JSON Schema description, or `NULL`.
#' @param .parents Parent names, set by [extend()].
#' @param .extra `ignore` drops unknown list fields; `forbid` rejects them.
#' @return A constructor of class `typed_struct`, also usable as a type.
#' @export
#' @seealso [extend()], [partial()], [list_of()], [fields()]
#' @examples
#' # define a struct: the printed form lists the fields and defaults
#' Account <- struct(
#'   "Account",
#'   id = int[1],
#'   credit = num[1] %default% 0,
#'   .description = "A customer account."
#' )
#' Account
#' fields(Account)
#'
#' # an instance is a classed named list, missing fields use their default
#' a <- Account(id = 1)
#' a$credit
#' a[["id"]]
#' class(a)
#' to_list(a)
#'
#' # fields are checked on creation
#' try(Account(id = "bad"))
#' try(Account(credit = 1))
#'
#' # and on assignment
#' a$credit <- 5
#' try(a$id <- "bad")
#'
#' # a plain list is parsed into a struct, unknown keys are ignored
#' from_list(Account, list(id = 2, extra = TRUE))
#'
#' # .extra = "forbid" rejects them
#' Strict <- struct("Strict", id = int[1], .extra = "forbid")
#' try(from_list(Strict, list(id = 2, extra = TRUE)))
#'
#' # structs nest, the path shows where a problem is
#' Pin <- struct("Pin", lat = num[1], lon = num[1])
#' Trip <- struct("Trip", label = chr[1], stops = list_of(Pin))
#' Trip(label = "commute", stops = list(list(lat = 52.5, lon = 13.4)))
#' try(Trip(label = "commute", stops = list(list(lat = "north", lon = 13.4))))
#'
#' # errors are conditions of class typed_error, with details in $problems
#' err <- tryCatch(Pin(lat = "a", lon = 1), typed_error = identity)
#' class(err)
#' err$problems[[1]]$path
#'
#' # if wrong input is routine, don't catch errors
#' res <- try_parse(Pin, list(lat = 1, lon = "x"))
#' res$ok
#' res$problems[[1]]$path
#' is_valid(Pin, list(lat = 1, lon = 2))
#'
#' # the description and types end up in the JSON Schema
#' to_json(schema(Account))
struct <- function(
  .name,
  ...,
  .description = NULL,
  .parents = character(),
  .extra = c("ignore", "forbid")
) {
  # dot-prefixed formals, like extend()'s `.parent`, so no field can ever
  # collide with them (e.g. a field called `name`, `parents` or `extra`).
  if (!is.character(.name) || length(.name) != 1)
    stop('struct() needs exactly one unnamed name: struct("User", ...)')
  ctor <- .struct_ctor(
    .name,
    .struct_fields(list(...)),
    .parents,
    .description,
    match.arg(.extra)
  )
  # scoped, so the previous constructor is not captured by this struct's closures
  local({
    prev <- get0(.name, envir = .registry, inherits = FALSE)
    if (!is.null(prev) && !identical(.sig(.spec(prev)), .sig(.spec(ctor))))
      warning(
        sprintf(
          "struct `%s` redefined; values and refs made earlier keep the previous definition",
          .name
        ),
        call. = FALSE
      )
  })
  assign(.name, ctor, envir = .registry)
  ctor
}

#' Validate field names and convert declared values to types.
#' @noRd
#' @examples
#' names(rdantic:::.struct_fields(list(a = int[1])))
.struct_fields <- function(fields) {
  nms <- names(fields)
  if (is.null(nms)) nms <- rep("", length(fields))
  if (length(fields) && any(!nzchar(nms)))
    stop("all struct fields must be named")
  .reject_reserved(nms, c(".args", ".spec_", ".spec_env_"), "field")
  lapply(fields, as_type)
}

#' Build a struct constructor without adding it to the registry.
#' @noRd
#' @examples
#' fields <- list(a = int[1])
#' rdantic:::.struct_ctor("Loose", fields, character(), NULL, "ignore")
.struct_ctor <- function(name, fields, parents, description, extra) {
  if (!is.null(description)) description <- .description(description)
  spec <- list(
    name = name,
    fields = fields,
    parents = parents,
    description = description,
    extra = extra
  )
  spec$validate <- function(x, path) {
    if (inherits(x, name)) return(x)
    # instances are lists, so a *different* struct must not be parsed as one
    if (inherits(x, "typed_instance"))
      return(.bad(path, paste0("<", name, ">"), .got(x)))
    if (is.list(x) && !is.data.frame(x))
      return(.new_instance(spec, x, path, spec_env))
    .bad(path, paste0("<", name, ">"), .got(x))
  }
  spec$schema <- function() {
    header <- list(type = "object", title = name)
    if (!is.null(description)) header$description <- description
    c(
      header,
      list(
        properties = lapply(
          stats::setNames(nm = .nm(fields)),
          function(n) .spec(fields[[n]])$schema()
        ),
        required = as.list(.required_fields(fields)),
        additionalProperties = FALSE
      )
    )
  }
  # instances carry this instead of `spec` itself: object.size() charges an
  # environment a small fixed cost rather than recursing into its contents
  spec_env <- list2env(spec, parent = emptyenv())
  .make_struct(spec, spec_env)
}

#' Add descriptions to a struct
#'
#' Descriptions appear in [schema()]. When the struct is handed to an LLM
#' (for example through [to_ellmer_type()]), the descriptions are the prompt
#' for each field: they tell the model what to put there.
#' `describe()` describes all fields of a struct at once; use [desc()] (or
#' `%doc%`) to describe a single type, e.g. when defining a field.
#' Assign the returned definition back to the struct name.
#'
#' @param x A struct.
#' @param ... Named descriptions for fields in `x`.
#' @param . The struct description, or `NULL` to keep the current one.
#' @return A new struct definition.
#' @export
#' @seealso [desc()] for describing a single type.
#' @examples
#' User <- struct("DescribedUser", id = int[1], name = chr[1]) |>
#'   describe(. = "An account user.", id = "Stable identifier.")
#' schema(User)$description # "An account user."
#' schema(User)$properties$id$description
#'
#' # the same with desc(): one type at a time, while defining the struct
#' User2 <- struct(
#'   "DescribedUser2",
#'   .description = "An account user.",
#'   id = desc(int[1], "Stable identifier."),
#'   name = chr[1]
#' )
#' schema(User2)$properties$id$description
describe <- function(x, ..., . = NULL) {
  if (!inherits(x, "typed_struct")) stop("describe() needs a struct")
  spec <- .spec(x)
  descriptions <- list(...)
  nms <- names(descriptions)
  if (is.null(nms)) nms <- rep("", length(descriptions))
  if (length(descriptions) && any(!nzchar(nms)))
    stop("all field descriptions must be named")
  if (anyDuplicated(nms)) stop("field descriptions must have unique names")
  unknown <- setdiff(nms, names(spec$fields))
  if (length(unknown))
    stop("unknown field description: ", paste(unknown, collapse = ", "))

  fields <- spec$fields
  for (name in nms) fields[[name]] <- desc(fields[[name]], descriptions[[name]])
  description <- if (is.null(.)) spec$description else .description(.)
  result <- .struct_ctor(spec$name, fields, spec$parents, description, spec$extra)
  if (inherits(x, "typed_struct")) assign(spec$name, result, envir = .registry)
  result
}

#' Build a constructor with one formal per declared field.
#' @noRd
#' @examples
#' spec <- rdantic:::.spec(struct("MkDemo", a = int[1], b = chr[1]))
#' args(rdantic:::.make_struct(spec))
.make_struct <- function(spec, spec_env = list2env(spec, parent = emptyenv())) {
  fields <- spec$fields
  ctor <- function() NULL
  formals(ctor) <- stats::setNames(
    rep(list(quote(expr = )), length(fields)),
    names(fields)
  )
  collect <- lapply(
    names(fields),
    function(n)
      bquote(if (!missing(.(as.name(n)))) .args[.(n)] <- list(.(as.name(n))))
  )
  body(ctor) <- as.call(c(
    as.name("{"),
    quote(.args <- list()),
    collect,
    quote({
      r <- .new_instance(.spec_, .args, "", .spec_env_)
      if (.is_bad(r)) .abort(r, .spec_$name)
      r
    })
  ))
  env <- new.env(parent = environment(.make_struct))
  env$.spec_ <- spec
  env$.spec_env_ <- spec_env
  environment(ctor) <- env
  attr(ctor, "spec") <- spec
  class(ctor) <- c("typed_struct", "type")
  ctor
}

#' Validate supplied fields and bind a struct instance.
#' @noRd
#' @examples
#' spec <- rdantic:::.spec(struct("NewDemo", a = int[1]))
#' rdantic:::.new_instance(spec, list(a = 1), "")
.new_instance <- function(spec, args, path, spec_env = spec) {
  vals <- .check_fields(
    spec$fields,
    args,
    path,
    spec$extra,
    paste0("<", spec$name, ">")
  )
  if (.is_bad(vals)) return(vals)
  .bind_instance(spec, vals, spec_env)
}

#' Attach the struct identity to validated field values.
#' @noRd
#' @examples
#' spec <- rdantic:::.spec(struct("BindDemo", a = int[1]))
#' rdantic:::.bind_instance(spec, list(a = 1L))
.bind_instance <- function(spec, vals, spec_env = spec)
  structure(
    vals[names(spec$fields)],
    class = c(spec$name, spec$parents, "typed_instance"),
    spec = spec_env
  )

#' Get struct field names
#'
#' @param x A struct, instance, S7 class or object, or a value accepted by
#'   [as_type()].
#' @return Field names in declaration order.
#' @export
#' @examples
#' Point <- struct("Point", x = num[1], y = num[1])
#' fields(Point)
fields <- function(x) {
  if (inherits(x, "typed_instance")) return(.nm(attr(x, "spec")$fields))
  if (.is_s7_object(x)) x <- .s7_class_of(x)
  if (.is_s7_class(x)) return(.nm(.s7_fields(x)))
  .nm(.spec(as_type(x))$fields)
}

#' Return list names, using character() for an empty list.
#' @noRd
#' @examples
#' rdantic:::.nm(list())
.nm <- function(x) {
  n <- names(x)
  if (is.null(n)) character() else n
}

#' Read a field by exact name or position.
#' @noRd
#' @examples
#' rdantic:::.get_field(struct("GetDemo", a = int[1])(a = 1), "a")
.get_field <- function(x, i) {
  if (is.numeric(i)) return(.subset2(x, i))
  f <- fields(x)
  if (!i %in% f)
    .abort_msg(sprintf(
      "<%s> has no field `%s`%s\n  fields: %s",
      class(x)[1],
      i,
      {
        h <- .did_you_mean(i, f)
        if (is.null(h)) "" else paste0(" -- ", h)
      },
      paste(f, collapse = ", ")
    ))
  .subset2(x, i)
}

#' Read a field from an instance
#'
#' Field names match exactly.
#' For example, `x$nam` errors if the field is `name`.
#'
#' @param x An instance.
#' @param name,i A field name or position.
#' @param ... Ignored.
#' @return The field value.
#' @rdname instance-get
#' @export
#' @examples
#' Card <- struct("Card", holder = chr[1], number = chr[1])
#' cc <- Card(holder = "Ada", number = "4111")
#' cc$holder
#' cc[["number"]]
#' try(cc$holdr)
`$.typed_instance` <- function(x, name) .get_field(x, name)

#' @rdname instance-get
#' @export
`[[.typed_instance` <- function(x, i, ...) .get_field(x, i)

#' Validate a replacement field and return a new instance.
#' @noRd
#' @examples
#' rdantic:::.set_field(struct("SetDemo", a = int[1])(a = 1), "a", 2)
.set_field <- function(x, name, value) {
  spec <- attr(x, "spec")
  t <- spec$fields[[name]]
  if (is.null(t))
    .abort(
      .bad(
        paste0("$", name),
        "<no such field>",
        .got(value),
        .did_you_mean(name, names(spec$fields))
      ),
      class(x)[1]
    )
  r <- .spec(t)$validate(value, paste0("$", name))
  if (.is_bad(r)) .abort(r, spec$name)
  y <- unclass(x)
  y[name] <- list(r)
  attr(y, "spec") <- spec
  class(y) <- class(x)
  y
}

#' Set a field on an instance
#'
#' The new value is checked against the field type. Assignment returns a new
#' instance; it does not modify aliases of the original.
#'
#' @param x An instance.
#' @param name,i A field name.
#' @param value The replacement value.
#' @return A new instance.
#' @rdname instance-set
#' @export
#' @examples
#' Job <- struct("Job", state = one_of("queued", "done"))
#' j <- Job(state = "queued")
#' j$state <- "done"
#' j$state
#' try(j$state <- "unknown")
`$<-.typed_instance` <- function(x, name, value) .set_field(x, name, value)

#' @rdname instance-set
#' @export
`[[<-.typed_instance` <- function(x, i, value) .set_field(x, i, value)

#' @rdname instance-set
#' @export
`[<-.typed_instance` <- function(x, i, value) {
  candidate <- unclass(x)
  if (missing(i)) candidate[] <- value else candidate[i] <- value
  if (!identical(names(candidate), names(x)))
    .abort_msg("Replacement must preserve the declared fields.")
  selected <- if (missing(i)) names(x) else names(candidate[i])
  for (n in unique(selected[!is.na(selected)]))
    x <- .set_field(x, n, candidate[[n]])
  x
}

#' Parse a list into a struct
#'
#' Nested lists are parsed as nested structs. Unknown fields are ignored unless
#' the struct uses `.extra = "forbid"`.
#'
#' @param struct A struct or value accepted by [as_type()].
#' @param x A named list.
#' @return A struct instance.
#' @export
#' @seealso [from_json()], [try_parse()]
#' @examples
#' Message <- struct("Message", topic = chr[1], size = int[1])
#' from_list(Message, list(topic = "orders", size = 12))
#' try(from_list(Message, list(topic = "orders")))
from_list <- function(struct, x) .entry(parse_as(struct, x), parsing = TRUE)

#' Get fields from a struct or S7 type.
#' @noRd
#' @examples
#' names(rdantic:::.members_of(struct("FieldsDemo", a = int[1]), "extend()"))
.members_of <- function(t, what) {
  s <- .spec(t)
  f <- if (!is.null(s$fields)) s$fields else s$s7_fields
  if (is.null(f))
    stop(what, " needs a struct or an S7 class, not ", s$name, call. = FALSE)
  f
}

#' Extend a struct
#'
#' The child inherits the parent's fields and class. Repeat a field name to
#' replace its type.
#'
#' @param .parent A struct or S7 class.
#' @param ... The child name, then any added or replacement fields.
#' @return A constructor of class `typed_struct`.
#' @export
#' @seealso [struct()], [partial()]
#' @examples
#' Animal <- struct("Animal", name = chr[1], legs = int[1])
#' Bird <- extend(Animal, "Bird", can_fly = lgl[1])
#' tweety <- Bird(name = "Tweety", legs = 2, can_fly = TRUE)
#' inherits(tweety, "Animal") # TRUE
extend <- function(.parent, ...) {
  ps <- .spec(as_type(.parent))
  fields <- .members_of(as_type(.parent), "extend()")
  args <- list(...)
  nms <- names(args)
  if (is.null(nms)) nms <- rep("", length(args))
  name <- args[[which(nms == "")[1]]]
  added <- lapply(args[nms != ""], as_type)
  fields[names(added)] <- added # a child may retype a parent's field
  do.call(
    struct,
    c(
      list(name),
      fields,
      list(.parents = c(ps$name, ps$parents), .extra = ps$extra)
    )
  )
}

#' Make a partial struct
#'
#' All fields become optional and defaults are removed. A missing field stays
#' `NULL` rather than taking the original default.
#'
#' @param .parent A struct or S7 class.
#' @param .name The new struct name.
#' @return A constructor of class `typed_struct`.
#' @export
#' @seealso [struct()], [extend()]
#' @examples
#' Post <- struct("Post", title = chr[1], draft = lgl[1] %default% TRUE)
#' PostPatch <- partial(Post)
#' patch <- PostPatch(title = "New title")
#' patch$draft # NULL, not TRUE
partial <- function(
  .parent,
  .name = paste0("Partial", .spec(as_type(.parent))$name)
) {
  fields <- lapply(.members_of(as_type(.parent), "partial()"), function(f) {
    s <- .spec(f)
    if (!isTRUE(s$has_default)) return(f | NULL)
    s$has_default <- NULL
    s$default <- NULL
    .rebuild(s) | NULL
  })
  do.call(struct, c(list(.name), fields))
}

#' Print a struct
#'
#' @param x A struct.
#' @param ... Ignored.
#' @return `x`, invisibly.
#' @export
#' @examples
#' print(struct("PrintDemo", id = int[1], tag = chr[1] %default% "none"))
print.typed_struct <- function(x, ...) {
  s <- .spec(x)
  .print_fields(paste0("<struct> ", s$name), s$fields)
  invisible(x)
}

#' Print a header and one line per field.
#' @noRd
#' @examples
#' rdantic:::.print_fields("<demo>", list(a = int[1], b = chr %default% "x"))
.print_fields <- function(header, fields) {
  w <- if (length(fields)) max(nchar(names(fields))) else 0L
  cat(header, "\n", sep = "")
  for (n in names(fields)) {
    f <- .spec(fields[[n]])
    cat(
      "  ",
      formatC(n, width = w, flag = "-"),
      " : ",
      f$name,
      if (isTRUE(f$has_default)) paste0(" = ", deparse1(f$default)),
      "\n",
      sep = ""
    )
  }
}

#' Format a value for instance printing.
#' @noRd
#' @examples
#' rdantic:::.fmt(1:3)
#' rdantic:::.fmt(data.frame(a = 1:2))
.fmt <- function(v) {
  if (inherits(v, "typed_instance") || .is_s7_object(v))
    paste0("<", class(v)[1], ">") else if (
    is.data.frame(v)
  )
    sprintf("<data.frame %d x %d>", nrow(v), ncol(v)) else if (is.list(v))
    sprintf("<list of %d>", length(v)) else if (
    inherits(v, c("Date", "POSIXct"))
  )
    paste(format(v), collapse = ", ") else {
    s <- deparse1(v)
    if (nchar(s) > 60) paste0(substr(s, 1, 57), "...") else s
  }
}

#' Print an instance
#'
#' @param x An instance.
#' @param ... Ignored.
#' @return `x`, invisibly.
#' @export
#' @examples
#' Box <- struct("Box", label = chr[1], items = list_of(chr[1]))
#' print(Box(label = "tools", items = list("hammer", "nail")))
print.typed_instance <- function(x, ...) {
  f <- fields(x)
  w <- if (length(f)) max(nchar(f)) else 0L
  cat("<", class(x)[1], ">\n", sep = "")
  for (n in f)
    cat(
      "  ",
      formatC(n, width = w, flag = "-"),
      " : ",
      .fmt(.subset2(x, n)),
      "\n",
      sep = ""
    )
  invisible(x)
}
