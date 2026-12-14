#' Check whether S7 is installed.
#' @noRd
#' @examples
#' rdantic:::.has_s7()
.has_s7 <- function() requireNamespace("S7", quietly = TRUE)

#' Check that S7 is installed before using S7 support.
#' @noRd
#' @examples
#' rdantic:::.need_s7("s7_type()")
.need_s7 <- function(what)
  if (!.has_s7()) stop(what, " needs the S7 package", call. = FALSE)

#' Identify S7 class objects.
#' @noRd
#' @examples
#' rdantic:::.is_s7_class(int)
.is_s7_class <- function(x) inherits(x, "S7_class")

#' Identify S7 instances, excluding class objects.
#' @noRd
#' @examples
#' rdantic:::.is_s7_object(1)
.is_s7_object <- function(x)
  inherits(x, "S7_object") && !inherits(x, "S7_class")

#' Get an S7 class name.
#' @noRd
#' @examples
#' if (requireNamespace("S7", quietly = TRUE))
#'   rdantic:::.s7_name(S7::new_class("Blip"))
.s7_name <- function(cls) {
  n <- attr(cls, "name")
  if (is.null(n)) "S7_object" else n
}

#' Map an S7 property class to an rdantic type.
#' @noRd
#' @examples
#' if (requireNamespace("S7", quietly = TRUE))
#'   rdantic:::.s7_prop_type(S7::class_character)
.s7_prop_type <- function(cl) {
  if (is.null(cl)) return(anything)
  if (.is_s7_class(cl)) return(s7_type(cl))
  if (inherits(cl, "S7_union"))
    return(Reduce(
      .union,
      lapply(
        unclass(cl)$classes,
        function(m) if (is.null(m)) null_t else .s7_prop_type(m)
      )
    ))
  if (inherits(cl, "S7_base_class"))
    return(switch(
      unclass(cl)$class,
      integer = int,
      double = num,
      character = chr,
      logical = lgl,
      list = list_of(anything),
      anything
    ))
  if (inherits(cl, "S7_S3_class"))
    return(switch(
      unclass(cl)$class[1],
      Date = date,
      POSIXct = datetime,
      data.frame = .s7_data_frame(),
      anything
    ))
  anything
}

# Accept data frames and parsed JSON row objects.
.s7_data_frame <- function()
  new_type(
    "data.frame",
    validate = function(x, path) {
      if (is.data.frame(x)) return(x)
      if (.ctx$parsing && is.list(x)) {
        y <- tryCatch(
          jsonlite::fromJSON(jsonlite::toJSON(x, auto_unbox = TRUE)),
          error = function(e) NULL
        )
        if (is.data.frame(y)) return(y)
      }
      .bad(path, "data.frame", .got(x))
    },
    schema = function()
      list(type = "array", items = list(type = "object"))
  )

#' Map S7 properties to rdantic field types.
#' @noRd
#' @examples
#' if (requireNamespace("S7", quietly = TRUE))
#'   names(rdantic:::.s7_fields(
#'     S7::new_class("Blop", properties = list(n = S7::class_double))
#'   ))
.s7_fields <- function(cls) {
  origin <- attr(cls, "rdantic_struct")
  if (!is.null(origin)) return(.spec(origin)$fields)
  props <- attr(cls, "properties")
  settable <- vapply(
    props,
    function(p) is.null(p$getter) || !is.null(p$setter),
    NA
  )
  lapply(props[settable], function(p) {
    t <- .s7_prop_type(p$class)
    d <- p$default
    # a quoted default is S7's business: it is evaluated per instance
    if (is.language(d)) {
      s <- .spec(t)
      s$s7_supplies_default <- TRUE
      .rebuild(s)
    } else if (is.null(d)) t else t %default% d
  })
}

#' Use an S7 class as a type
#'
#' S7 properties are mapped to rdantic types where possible; unmapped properties
#' accept any value.
#' Lists are parsed into S7 objects using those property types.
#'
#' @param cls An S7 class from `S7::new_class()`.
#' @return A type.
#' @export
#' @seealso [as_s7_class()] for the reverse conversion.
#' @examples
#' if (requireNamespace("S7", quietly = TRUE)) {
#'   library(S7)
#'
#'   # base S7: a class with typed properties, checked on creation
#'   # and on assignment, but only for objects you build with Point()
#'   Point <- S7::new_class(
#'     "Point",
#'     properties = list(x = S7::class_double, y = S7::class_double)
#'   )
#'   p <- Point(x = 1, y = 2)
#'   p@x
#'   try(Point(x = "a", y = 2))
#'   try(p@x <- "a")
#'
#'   # S7 has no way to check a plain list or a function argument
#'   try(Point(list(x = 1, y = 2)))
#'
#'   # rdantic: s7_type() turns the class into an rdantic type
#'   PointType <- s7_type(Point)
#'   # printing shows the property types, like a struct
#'   PointType
#'
#'   # a list is parsed into a Point, using the property types
#'   from_list(PointType, list(x = 1, y = 2))
#'
#'   # failures are reported per field, all at once
#'   try(from_list(PointType, list(x = "a")))
#'
#'   # extra keys are ignored
#'   from_list(PointType, list(x = 1, y = 2, z = 3))
#'
#'   # an existing Point passes, anything else does not
#'   PointType(p)
#'   try(PointType(1))
#'
#'   # together: a typed function that takes S7 objects or plain lists
#'   norm1 <- fn(pt = PointType, ~ num[1], { abs(pt@x) + abs(pt@y) })
#'   norm1(p)
#'   norm1(list(x = -1, y = 2))
#'   try(norm1(list(x = 1)))
#'
#'   # S7 validators still run when rdantic builds the object
#'   Range <- S7::new_class(
#'     "Range",
#'     properties = list(lo = S7::class_double, hi = S7::class_double),
#'     validator = function(self) if (self@lo > self@hi) "lo must be <= hi"
#'   )
#'   # this triggers the S7 validator
#'   from_list(s7_type(Range), list(lo = 1, hi = 3))
#'   try(from_list(s7_type(Range), list(lo = 3, hi = 1)))
#'
#'   # the class also gives a JSON Schema
#'   to_json(schema(PointType))
#'
#'   # the same in pure rdantic: a rule on the struct checks several fields
#'   RangeR <- struct("Range", lo = num[1], hi = num[1])[.$lo <= .$hi]
#'   from_list(RangeR, list(lo = 1, hi = 3))
#'   try(from_list(RangeR, list(lo = 3, hi = 1)))
#' }
s7_type <- function(cls) {
  .need_s7("s7_type()")
  if (!.is_s7_class(cls))
    stop("s7_type() needs an S7 class, as returned by S7::new_class()")
  name <- .s7_name(cls)
  label <- paste0("<", name, ">")
  fields <- .s7_fields(cls)
  s7_defaults <- names(fields)[vapply(
    fields,
    function(f) isTRUE(.spec(f)$s7_supplies_default),
    NA
  )]
  origin <- attr(cls, "rdantic_struct")
  extra <- if (is.null(origin)) "ignore" else .spec(origin)$extra
  new_type(
    name,
    validate = function(x, path) {
      if (.is_s7_object(x))
        return(if (S7::S7_inherits(x, cls)) x else .bad(path, label, .got(x)))
      # a struct instance is a list, but it is not this class's shape
      if (inherits(x, "typed_instance")) return(.bad(path, label, .got(x)))
      if (!is.list(x) || is.data.frame(x)) return(.bad(path, label, .got(x)))
      omitted_defaults <- setdiff(s7_defaults, names(x))
      vals <- .check_fields(fields[setdiff(names(fields), omitted_defaults)], x, path, extra, label)
      if (.is_bad(vals)) return(vals)
      do.call(cls, vals[!vapply(vals, is.null, NA)])
    },
    # a generated class keeps its struct's schema, so the description survives
    schema = if (!is.null(origin)) .spec(origin)$schema else
      function()
        list(
          type = "object",
          title = name,
          properties = lapply(
            stats::setNames(nm = .nm(fields)),
            function(n) .spec(fields[[n]])$schema()
          ),
          required = as.list(setdiff(.required_fields(fields), s7_defaults)),
          additionalProperties = FALSE
        ),
    s7_class = cls,
    s7_fields = fields
  )
}

# Cache generated S7 classes by name and field signature.
.s7_cache <- new.env(parent = emptyenv())

# Build an S7 setter that validates with an rdantic field type.
.s7_setter <- function(field, t, owner, optional) {
  force(field)
  force(t)
  force(owner)
  force(optional)
  path <- paste0("@", field)
  function(self, value) {
    r <- .entry(.spec(t)$validate(value, path))
    if (.is_bad(r)) {
      if (is.null(value) && !optional)
        r <- .bad(path, .spec(t)$name, "<missing>")
      .abort(r, paste0("<", owner, ">"))
    }
    S7::`prop<-`(self, field, check = FALSE, value = r)
  }
}

# Choose the parent class and properties for a generated S7 class.
.s7_split <- function(name, fields, parent_cls) {
  if (is.null(parent_cls))
    return(list(parent = S7::S7_object, own = fields))
  inherited <- .s7_fields(parent_cls)
  shared <- intersect(names(inherited), names(fields))
  retyped <- shared[vapply(
    shared,
    function(n)
      !identical(.spec(inherited[[n]])$name, .spec(fields[[n]])$name),
    NA
  )]
  if (length(retyped)) {
    warning(
      sprintf(
        "<%s> retypes %s, which S7 cannot override on a parent class; the S7 class is flattened and does not inherit from <%s>",
        name,
        paste0("`", retyped, "`", collapse = ", "),
        .s7_name(parent_cls)
      ),
      call. = FALSE
    )
    return(list(parent = S7::S7_object, own = fields))
  }
  list(
    parent = parent_cls,
    own = fields[setdiff(names(fields), names(inherited))]
  )
}

# Build an S7 class from typed fields.
.s7_build <- function(name, own, parent, origin) {
  props <- lapply(stats::setNames(nm = names(own)), function(n) {
    fs <- .spec(own[[n]])
    S7::new_property(
      S7::class_any,
      default = if (isTRUE(fs$has_default)) fs$default,
      setter = .s7_setter(n, own[[n]], name, isTRUE(fs$has_default))
    )
  })
  # package = NULL: the class belongs to the caller's struct, not to rdantic
  cls <- S7::new_class(name, parent = parent, package = NULL, properties = props)
  attr(cls, "rdantic_struct") <- origin
  .s7_origins[[.s7_name(cls)]] <- cls
  cls
}

# S7 >= 1.0 drops custom attributes from S7::S7_class(obj), so generated
# classes are remembered by name and matched by their constructor.
.s7_origins <- new.env(parent = emptyenv())

#' Get the S7 class of an object, keeping rdantic's struct attribute.
#' @noRd
#' @examples
#' if (requireNamespace("S7", quietly = TRUE)) {
#'   Pt <- s7_struct("ClassOfDemo", x = num[1])
#'   rdantic:::.s7_class_of(Pt(x = 1))
#' }
.s7_class_of <- function(x) {
  cls <- S7::S7_class(x)
  if (!is.null(attr(cls, "rdantic_struct"))) return(cls)
  known <- .s7_origins[[.s7_name(cls)]]
  same <- !is.null(known) &&
    identical(attr(known, "constructor"), attr(cls, "constructor"))
  if (same) known else cls
}

#' Define an S7 class with rdantic field types
#'
#' Fields use rdantic types and are checked on construction and property
#' assignment. Use [as_s7_class()] to convert an existing struct instead.
#'
#' @param .name A single class name.
#' @param ... Named fields and their types.
#' @param .description The JSON Schema description, or `NULL`.
#' @param .parent An S7 parent class, or `NULL`.
#' @param .extra `ignore` drops unknown input fields; `forbid` rejects them.
#' @return An S7 class.
#' @export
#' @seealso [as_s7_class()], [struct()]
#' @examples
#' if (requireNamespace("S7", quietly = TRUE)) {
#'   library(S7)
#'   Account <- s7_struct("Account", id = int[1], credit = num[1] %default% 0)
#'   account <- Account(id = 1)
#'   account@credit # 0, the default
#'   account@credit <- 10L # stored as double
#'   typeof(account@credit)
#'   try(account@id <- "bad")
#'
#'   # cross-field checks: put an S7 validator on a parent class
#'   RangeBase <- new_class(
#'     "RangeBase",
#'     abstract = TRUE,
#'     validator = function(self) if (self@lo > self@hi) "lo must be <= hi"
#'   )
#'   Range <- s7_struct(
#'     "Range",
#'     lo = num[1],
#'     hi = num[1],
#'     .parent = RangeBase
#'   )
#'   Range(lo = 1, hi = 3)
#'   try(Range(lo = "a", hi = 1)) # field types: rdantic
#'   try(Range(lo = 3, hi = 1)) # relation between fields: S7 validator
#'
#'   # the pure rdantic version of the same check uses a rule on a struct
#'   RangeR <- struct("Range", lo = num[1], hi = num[1])[.$lo <= .$hi]
#'   from_list(RangeR, list(lo = 1, hi = 3))
#'   try(from_list(RangeR, list(lo = 3, hi = 1)))
#' }
s7_struct <- function(
  .name,
  ...,
  .description = NULL,
  .parent = NULL,
  .extra = c("ignore", "forbid")
) {
  .need_s7("s7_struct()")
  if (!is.character(.name) || length(.name) != 1)
    stop('s7_struct() needs exactly one unnamed name: s7_struct("User", ...)')
  if (!is.null(.parent) && !.is_s7_class(.parent))
    stop("s7_struct() needs .parent to be an S7 class, or NULL")
  fields <- if (is.null(.parent)) list() else .s7_fields(.parent)
  own <- .struct_fields(list(...))
  fields[names(own)] <- own # a child may retype a parent's property
  origin <- .struct_ctor(
    .name,
    fields,
    if (is.null(.parent)) character() else .s7_name(.parent),
    .description,
    match.arg(.extra)
  )
  split <- .s7_split(.name, fields, .parent)
  .s7_build(.name, split$own, split$parent, origin)
}

#' Convert a struct to an S7 class
#'
#' The S7 properties validate and coerce through the struct's field types.
#' Retyping an inherited field flattens the S7 hierarchy with a warning.
#'
#' @param x A struct or value accepted by [as_type()] that resolves to one.
#' @param .name The class name; defaults to the struct name.
#' @return An S7 class.
#' @export
#' @seealso [s7_struct()], [s7_type()] for the reverse conversion.
#' @examples
#' if (requireNamespace("S7", quietly = TRUE)) {
#'   library(S7)
#'   Record <- struct("Record", id = int[1])
#'   S7Record <- as_s7_class(Record)
#'   record <- S7Record(id = 1)
#'   record@id
#'   try(record@id <- "bad")
#' }
as_s7_class <- function(x, .name = NULL) {
  .need_s7("as_s7_class()")
  t <- as_type(x)
  s <- .spec(t)
  if (is.null(s$fields))
    stop("as_s7_class() needs a struct, not ", s$name)
  name <- if (is.null(.name)) s$name else .name
  key <- paste0(name, "\r", .sig(s))
  hit <- get0(key, envir = .s7_cache, inherits = FALSE)
  if (!is.null(hit)) return(hit)

  pctor <- if (length(s$parents))
    if (length(s$parent_ctors)) s$parent_ctors[[1]] else
      .find_struct(s$parents[1], emptyenv())
  split <- .s7_split(
    name,
    s$fields,
    if (is.null(pctor)) NULL else as_s7_class(pctor)
  )
  cls <- .s7_build(name, split$own, split$parent, t)
  assign(key, cls, envir = .s7_cache)
  cls
}
