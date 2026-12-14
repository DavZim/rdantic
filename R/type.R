#' Create a type
#'
#' A type validates values when called and stores its schema and other metadata.
#'
#' @param name Type name used in messages.
#' @param validate `function(x, path)` returning a value or a
#'   [problem()] result.
#' @param schema `function()` returning a JSON Schema fragment.
#' @param ... Extra entries stored in the type spec.
#' @return An object of class `type`.
#' @export
#' @examples
#' # validate returns the value, or a problem() to reject it
#' even <- new_type("even", function(x, path) {
#'   if (!is.numeric(x)) return(problem(path, "even", type_of(x)))
#'   if (any(x %% 2 != 0)) return(problem(path, "even", type_of(x), "odd"))
#'   x
#' })
#' even(c(2, 4))
#' try(even(3))
#' try(even("a"))
#'
#' # the type works in structs, where path points to the field
#' Slot <- struct("Slot", n = even)
#' try(Slot(n = 3))
#'
#' # schema is optional, but shows up in schema()
#' even2 <- new_type(
#'   "even",
#'   function(x, path) x,
#'   schema = function() list(type = "integer", multipleOf = 2)
#' )
#' schema(even2)
new_type <- function(name, validate, schema = function() list(), ...) {
  spec <- c(list(name = name, validate = validate, schema = schema), list(...))
  self <- function(x) {
    r <- .entry(spec$validate(x, ""))
    if (.is_bad(r)) .abort(r, spec$name)
    r
  }
  attr(self, "spec") <- spec
  class(self) <- "type"
  self
}

#' Return the metadata stored on a type.
#' @noRd
#' @examples
#' names(rdantic:::.spec(int))
.spec <- function(t) attr(t, "spec")

#' Rebuild a type from its metadata.
#' @noRd
#' @examples
#' s <- rdantic:::.spec(int)
#' s$name <- "whole_number"
#' rdantic:::.rebuild(s)
.rebuild <- function(spec)
  if (!is.null(spec$fields)) .make_struct(spec) else do.call(new_type, spec)

#' Convert a value to a type
#'
#' Accepts an existing type, `NULL`, a struct name, or an S7 class.
#'
#' @param x A type, `NULL`, a struct name, or an S7 class.
#' @param env Environment used to look up a struct name.
#' @return A type.
#' @export
#' @examples
#' as_type(int)
#' as_type(NULL)
#' as_type("User")
as_type <- function(x, env = parent.frame()) {
  force(env)
  if (inherits(x, "type")) return(x)
  if (is.null(x)) return(null_t)
  if (.is_s7_class(x) || inherits(x, "S7_union")) return(.s7_prop_type(x))
  if (is.character(x) && length(x) == 1) return(ref(x, env))
  stop("not a type: ", deparse1(substitute(x)))
}

#' Print a type
#'
#' @param x A type.
#' @param ... Ignored.
#' @return `x`, invisibly.
#' @export
#' @examples
#' print(int[1])
#' print(int[1][. > 0] %default% 1L)
#'
#' # S7 types list their properties
#' if (requireNamespace("S7", quietly = TRUE)) {
#'   Point <- S7::new_class(
#'     "Point",
#'     properties = list(x = S7::class_double, y = S7::class_double)
#'   )
#'   print(s7_type(Point))
#' }
print.type <- function(x, ...) {
  s <- .spec(x)
  if (!is.null(s$s7_fields)) {
    .print_fields(paste0("<s7> ", s$name), s$s7_fields)
    return(invisible(x))
  }
  cat(
    "<type> ",
    s$name,
    if (isTRUE(s$has_default)) paste0("  (default: ", deparse1(s$default), ")"),
    "\n",
    sep = ""
  )
  invisible(x)
}

#' Validate a value
#'
#' Validates `x` against `t`.
#' Returns the validated value or throws an error.
#'
#' @param t A type or value accepted by [as_type()].
#' @param x Value to validate.
#' @return The validated value, possibly coerced.
#' @export
#' @examples
#' parse_as(int, c(1, 2))
#' try(parse_as(int[1], "3"))
parse_as <- function(t, x) {
  t <- as_type(t)
  r <- .entry(.spec(t)$validate(x, ""))
  if (.is_bad(r)) .abort(r, .spec(t)$name)
  r
}

#' Validate without throwing
#'
#' @param t A type or value accepted by [as_type()].
#' @param x Value to validate.
#' @return A list with `ok`, `value`, and `problems`.
#' @export
#' @examples
#' try_parse(int[1], 1)
#' result <- try_parse(int[1], "x")
#' result$ok
#' result$problems[[1]]$hint # Why validation failed
try_parse <- function(t, x) {
  tryCatch(
    {
      t <- as_type(t)
      r <- .entry(.spec(t)$validate(x, ""))
      if (.is_bad(r)) list(ok = FALSE, value = NULL, problems = unclass(r)) else
        list(ok = TRUE, value = r, problems = list())
    },
    typed_error = function(e)
      list(ok = FALSE, value = NULL, problems = e$problems)
  )
}

#' Test whether a value satisfies a type
#'
#' @param t A type or value accepted by [as_type()].
#' @param x Value to test.
#' @return `TRUE` or `FALSE`.
#' @export
#' @examples
#' is_valid(int[1], 3)
#' is_valid(int[1], 3.5)
is_valid <- function(t, x) isTRUE(try_parse(t, x)$ok)

#' Get a type's JSON Schema
#'
#' @param t A type or value accepted by [as_type()].
#' @return A JSON Schema fragment as a list.
#' @export
#' @examples
#' schema(int[1])
schema <- function(t) .spec(as_type(t))$schema()

#' Build a type from a predicate
#'
#' Use this for validation rules not covered by the built-in types.
#'
#' @param name Type name shown in errors.
#' @param test `function(x)` returning `TRUE` for accepted values.
#' @param coerce Optional conversion tried when validation fails.
#' @param json JSON Schema type name.
#' @param scalar Whether length-one values serialize as JSON scalars.
#' @return A type.
#' @export
#' @examples
#' # test: a function that returns TRUE for accepted values
#' is_hex <- function(x) is.character(x) && grepl("^#[0-9a-f]{6}$", x)
#' hex <- type_from("hex", is_hex)
#' hex("#00ff99")
#' try(hex("green"))
#'
#' # name is what shows up in error messages and printed types
#' positive <- type_from("positive", function(x) is.numeric(x) && all(x > 0))
#' positive
#' positive(c(1, 2))
#' try(positive(-1))
#'
#' # coerce: tried when the test fails, the result must pass the test
#' percent <- type_from(
#'   "percent",
#'   function(x) is.double(x) && all(x >= 0 & x <= 100),
#'   coerce = as.double
#' )
#' percent(50L)
#' percent("50")
#' try(percent(150L))
#'
#' # coerce is skipped in strict mode
#' options(rdantic.strict = TRUE)
#' try(percent(50L))
#' options(rdantic.strict = FALSE)
#'
#' # json: the JSON Schema type
#' schema(percent)$type
#' percent_json <- type_from(
#'   "percent",
#'   function(x) is.double(x) && all(x >= 0 & x <= 100),
#'   json = "number"
#' )
#' schema(percent_json)$type
#'
#' # scalar: length-one values are written as JSON scalars, not arrays
#' code <- type_from(
#'   "code",
#'   function(x) is.character(x) && length(x) == 1 && nchar(x) == 3,
#'   scalar = TRUE
#' )
#' codes <- type_from("codes", is.character)
#' Item <- struct("Item", code = code, codes = codes)
#' to_json(Item(code = "abc", codes = "abc"), pretty = FALSE)
type_from <- function(
  name,
  test,
  coerce = NULL,
  json = "string",
  scalar = FALSE
) {
  force(test)
  new_type(
    name,
    validate = function(x, path) {
      if (isTRUE(test(x))) return(x)
      if (!.strict() && !is.null(coerce)) {
        y <- tryCatch(coerce(x), error = function(e) NULL)
        if (!is.null(y) && isTRUE(test(y))) return(y)
      }
      .bad(path, name, .got(x))
    },
    schema = function() list(type = json),
    scalar = scalar
  )
}
