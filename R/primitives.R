#' Primitive types reject classed atomic values.
#' @noRd
#' @examples
#' rdantic:::.plain(1:3)
#' rdantic:::.plain(Sys.Date())
.plain <- function(x) is.null(oldClass(x))

#' Build a primitive vector type.
#' @noRd
#' @examples
#' raw_t <- rdantic:::.atomic("raw", is.raw, NULL, "string", raw())
#' raw_t(as.raw(1:3))
.atomic <- function(name, test, coerce = NULL, json = name, empty)
  new_type(
    name,
    validate = function(x, path) {
      if (is.null(oldClass(x)) && test(x)) return(x) # nothing to look up
      strict <- if (is.null(.ctx$strict))
        isTRUE(getOption("rdantic.strict", FALSE)) else .ctx$strict
      # lax, and only while parsing: an unnamed list of scalars (how jsonlite
      # parses a JSON array) is a vector
      if (
        !strict &&
          .ctx$parsing &&
          is.list(x) &&
          !is.data.frame(x) &&
          !inherits(x, "typed_instance") &&
          is.null(names(x))
      ) {
        if (!length(x)) x <- empty else {
          x[vapply(x, is.null, NA)] <- NA
          if (all(lengths(x) == 1) && all(vapply(x, is.atomic, NA)))
            x <- unlist(x)
        }
        if (is.null(oldClass(x)) && test(x)) return(x)
      }
      coerced <- if (!is.null(coerce)) coerce(x)
      if (!strict && !is.null(coerced)) return(coerced)
      .bad(
        path,
        name,
        .got(x),
        if (strict && !is.null(coerced))
          "rdantic.strict = TRUE, so no coercion was attempted" else
          .coerce_hint(name, x)
      )
    },
    schema = function() list(type = "array", items = list(type = json)),
    empty = empty
  )

#' Explain why a primitive value could not be coerced.
#' @noRd
#' @examples
#' rdantic:::.coerce_hint("int", 1.5)
#' rdantic:::.coerce_hint("int", 1e10)
#' rdantic:::.coerce_hint("num", "7")
.coerce_hint <- function(name, x) {
  if (name %in% c("int", "num") && is.character(x))
    return("strings are never parsed implicitly")
  if (name == "int" && is.double(x) && .plain(x)) {
    if (any(abs(x) > .Machine$integer.max, na.rm = TRUE))
      return("outside integer range; use num")
    return("not a whole number")
  }
  if (name == "lgl" && is.numeric(x)) return("0/1 is not TRUE/FALSE")
  if (!.plain(x) && is.atomic(x))
    return(paste0("a <", class(x)[1], "> is never silently unclassed"))
  NULL
}

#' Primitive vector types
#'
#' Validate atomic vectors. Coercion is limited to lossless conversions; set
#' `options(rdantic.strict = TRUE)` to disable it.
#'
#' @format Objects of class `type`.
#' @param x Value to validate.
#' @name primitives
#' @seealso [date], [fct()], [type_from()]
#' @examples
#' # whole doubles become integers, nothing gets rounded
#' int(c(1, 2))
#' try(int(1.5))
#'
#' # integers become doubles
#' num(2L)
#'
#' # strings are never parsed
#' try(int("3"))
#' try(num("1.5"))
#'
#' # no implicit conversion between types
#' chr("a")
#' try(chr(1))
#' lgl(TRUE)
#' try(lgl(1))
#'
#' # without [ ] any length is accepted, including zero
#' int(integer(0))
#'
#' # [n] fixes the length
#' int[2](c(1, 2))
#' try(int[2](1))
#'
#' # [rule] checks the values, `.` is the value
#' num[. > 0](c(1, 2))
#' try(num[. > 0](c(1, -2)))
#'
#' # & combines conditions inside a rule, chained [ ] work too
#' num[. > 0 & . < 10](5)
#' try(num[. > 0 & . < 10](12))
#' try(num[. > 0 & . < 10](-1))
#' num[. > 0][. < 10](5)
#' try(num[. > 0][. < 10](12))
#' int[2][. > 0 & . < 10](c(1, 2))
#' try(int[2][. > 0 & . < 10](c(1, 20)))
#'
#' # | allows alternatives, | NULL makes a value optional
#' (int[1] | chr[1])("seven")
#' try((int[1] | chr[1])(TRUE))
#' (int[1] | NULL)(NULL)
#' try((int[1] | NULL)("a"))
NULL

#' @rdname primitives
#' @export
int <- .atomic(
  "int",
  is.integer,
  function(x)
    if (
      .plain(x) &&
        is.double(x) &&
        all(x == trunc(x) & abs(x) <= .Machine$integer.max, na.rm = TRUE)
    )
      as.integer(x),
  "integer",
  integer()
)

#' @rdname primitives
#' @export
num <- .atomic(
  "num",
  is.double,
  function(x) if (.plain(x) && is.integer(x)) as.double(x),
  "number",
  double()
)

#' @rdname primitives
#' @export
chr <- .atomic(
  "chr",
  is.character,
  function(x) if (is.factor(x)) as.character(x),
  "string",
  character()
)

#' @rdname primitives
#' @export
lgl <- .atomic("lgl", is.logical, NULL, "boolean", logical())

#' @rdname primitives
#' @export
anything <- new_type("anything", function(x, path) x)

#' @rdname primitives
#' @export
null_t <- new_type(
  "NULL",
  function(x, path) if (is.null(x)) NULL else .bad(path, "NULL", .got(x)),
  function() list(type = "null")
)
