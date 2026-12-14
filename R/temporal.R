#' Build a date or time type.
#' @noRd
#' @examples
#' rdantic:::.temporal(
#'   "ymd", "Date", function(x) as.Date(x, "%Y-%m-%d"),
#'   "YYYY-MM-DD", "date", as.Date(character())
#' )("2024-05-17")
.temporal <- function(name, cls, parse, shape, json, empty)
  new_type(
    name,
    validate = function(x, path) {
      if (inherits(x, cls)) return(x)
      strict <- .strict()
      if (
        !strict &&
          .ctx$parsing &&
          is.list(x) &&
          !is.data.frame(x) &&
          is.null(names(x)) &&
          length(x) &&
          all(lengths(x) == 1)
      )
        x <- unlist(x)
      # ISO-8601 text is the only unambiguous serialisation of an instant, so
      # unlike numbers it is parsed -- but never silently to NA
      if (!strict && is.character(x)) {
        y <- suppressWarnings(parse(x))
        if (!any(is.na(y) & !is.na(x))) return(y)
        return(.bad(path, name, .got(x), paste("expected", shape)))
      }
      .bad(
        path,
        name,
        .got(x),
        if (is.numeric(x)) paste0("wrap it explicitly: as.", cls[1], "()")
      )
    },
    schema = function()
      list(type = "array", items = list(type = "string", format = json)),
    empty = empty
  )

#' Date and time types
#'
#' `date` accepts `Date` values and ISO dates. `datetime` accepts `POSIXct`
#' values and ISO date-times.
#'
#' @format Objects of class `type`.
#' @param x Value to validate.
#' @name datetimes
#' @seealso [primitives], [fct()]
#' @examples
#' # ISO text is parsed, Date objects pass as they are
#' date("2024-05-17")
#' date(as.Date("2024-05-17"))
#' datetime("2024-05-17T09:30:00")
#'
#' # text that does not parse is an error, never a silent NA
#' try(date("17/05/2024"))
#'
#' # numbers are not dates, and dates are not numbers
#' try(date(19860))
#' try(num(Sys.Date()))
#'
#' # [1] fixes the length, vectors work too
#' date[1]
#' parse_as(date, c("2024-01-01", "2024-06-30"))
#' try(date[1](c("2024-01-01", "2024-06-30")))
NULL

#' @rdname datetimes
#' @export
date <- .temporal(
  "date",
  "Date",
  function(x) as.Date(x, format = "%Y-%m-%d"),
  "YYYY-MM-DD",
  "date",
  as.Date(character())
)

#' @rdname datetimes
#' @export
datetime <- .temporal(
  "datetime",
  "POSIXct",
  function(x) {
    y <- as.POSIXct(x, tz = "UTC", format = "%Y-%m-%dT%H:%M:%OS")
    miss <- is.na(y) & !is.na(x)
    if (any(miss))
      y[miss] <- as.POSIXct(x[miss], tz = "UTC", format = "%Y-%m-%d %H:%M:%OS")
    y
  },
  "YYYY-MM-DDThh:mm:ss",
  "date-time",
  as.POSIXct(character(), tz = "UTC")
)

#' Factor type
#'
#' With levels, accepts factors with those levels and converts matching strings.
#' Without levels, accepts factors without converting.
#'
#' @param ... Allowed levels, in order.
#' @return A type.
#' @export
#' @seealso [one_of()], [primitives]
#' @examples
#' # a fixed, ordered set of levels
#' size <- fct("low", "mid", "high")
#' size("mid")
#'
#' # matching text is converted, the levels stay as declared
#' levels(size(c("high", "low")))
#' try(size("enormous"))
#'
#' # without levels, any factor passes and nothing is converted
#' fct()(factor("anything"))
#' try(fct()("anything"))
#'
#' # the levels end up in the JSON Schema
#' schema(size)
fct <- function(...) {
  levs <- as.character(c(...))
  name <- if (!length(levs)) "fct()" else
    sprintf("fct(%s)", paste(encodeString(levs, quote = '"'), collapse = ", "))
  new_type(
    name,
    validate = function(x, path) {
      if (is.factor(x) && (!length(levs) || identical(levels(x), levs)))
        return(x)
      if (!length(levs)) return(.bad(path, name, .got(x)))
      chx <- if (is.factor(x)) as.character(x) else x
      if (!.strict() && is.character(chx) && all(is.na(chx) | chx %in% levs))
        return(factor(chx, levels = levs))
      .bad(
        path,
        name,
        .got(x),
        if (is.character(chx))
          paste("levels are", paste(levs, collapse = ", "))
      )
    },
    schema = function()
      list(
        type = "array",
        items = if (length(levs)) list(type = "string", enum = as.list(levs)) else
          list(type = "string")
      ),
    empty = if (length(levs)) factor(character(), levels = levs) else factor()
  )
}
