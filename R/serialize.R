#' Convert instances to lists
#'
#' Converts nested instances recursively; other values keep their shape.
#'
#' @param x An instance or any other value.
#' @return The same structure with instances replaced by named lists.
#' @export
#' @examples
#' Point <- struct("Point", x = num[1], y = num[1])
#' Route <- struct("Route", start = Point)
#' to_list(Route(start = Point(x = 1, y = 2)))
to_list <- function(x) {
  if (inherits(x, "typed_instance"))
    lapply(
      stats::setNames(nm = fields(x)),
      function(f) to_list(.subset2(x, f))
    ) else if (.is_s7_object(x))
    lapply(
      stats::setNames(nm = fields(x)),
      function(f) to_list(S7::prop(x, f))
    ) else if (
    is.list(x) && !is.data.frame(x)
  )
    lapply(x, to_list) else x
}

#' Convert an instance to a list
#'
#' @param x An instance.
#' @param ... Ignored.
#' @return A named list.
#' @export
#' @examples
#' Rgb <- struct("Rgb", r = int[1], g = int[1], b = int[1])
#' as.list(Rgb(r = 1, g = 2, b = 3)) |> str()
as.list.typed_instance <- function(x, ...) to_list(x)

#' Check that jsonlite is available before JSON conversion.
#' @noRd
#' @examples
#' rdantic:::.need_jsonlite()
.need_jsonlite <- function()
  if (!requireNamespace("jsonlite", quietly = TRUE))
    stop("to_json()/from_json() need the jsonlite package", call. = FALSE)

#' Convert a value to JSON
#'
#' Declared scalar types such as `int[1]` become JSON scalars. Other vectors
#' become arrays, including vectors of length one.
#'
#' @param x An instance, schema, or value accepted by jsonlite.
#' @param pretty Whether to indent the JSON.
#' @param ... Passed to [jsonlite::toJSON()].
#' @return A `json` string.
#' @export
#' @seealso [from_json()], [schema()]
#' @examples
#' Tags <- struct("Tags", id = int[1], tags = chr)
#' to_json(Tags(id = 3, tags = "r")) # tags is ["r"], not "r"
#' to_json(Tags(id = 3, tags = c("r", "s")))
to_json <- function(x, pretty = TRUE, ...) {
  .need_jsonlite()
  jsonlite::toJSON(
    .json_ready(x, NULL),
    auto_unbox = TRUE,
    null = "null",
    na = "null",
    dataframe = "rows",
    pretty = pretty,
    digits = NA,
    ...
  )
}

#' Convert a type or schema for ellmer
#'
#' Makes every JSON Schema property required, as ellmer expects, without
#' changing the input schema.
#'
#' @param x An rdantic type or JSON Schema list from [schema()].
#' @return An ellmer type.
#' @export
#' @examples
#' if (requireNamespace("ellmer", quietly = TRUE)) {
#'   # an rdantic struct as an ellmer type
#'   Maybe <- struct("Maybe", value = int[1] | NULL)
#'   to_ellmer_type(Maybe)
#' }
#'
#' \dontrun{
#' # structured extraction: needs an API key, so it is not run here
#' library(ellmer)
#' Person <- struct("Person", name = chr[1], age = int[1][. >= 0])
#'
#' chat <- chat_openai()
#' answer <- chat$chat_structured(
#'   "Ada Lovelace was 36 when she died.",
#'   type = to_ellmer_type(Person)
#' )
#'
#' # validate the reply, then work with a typed object
#' person <- from_list(Person, answer)
#' person$age
#' }
to_ellmer_type <- function(x) {
  if (!requireNamespace("ellmer", quietly = TRUE))
    stop("to_ellmer_type() needs the ellmer package", call. = FALSE)

  x <- if (is.list(x) && !inherits(x, "typed_struct")) x else schema(x)
  x <- .ellmer_schema(x)
  ellmer::type_from_schema(to_json(x))
}

# Copy a schema and mark each property as required for ellmer.
.ellmer_schema <- function(x) {
  if (!is.list(x)) return(x)
  if (!is.null(x$properties) && is.list(x$properties))
    x$required <- as.list(names(x$properties))
  lapply(x, .ellmer_schema)
}

#' Prepare values for JSON using their declared types.
#' @noRd
#' @examples
#' rdantic:::.json_ready("a", chr)
#' rdantic:::.json_ready("a", chr[1])
.json_ready <- function(x, t) {
  s <- if (is.null(t)) NULL else .spec(t)
  if (inherits(x, "typed_instance")) {
    fs <- attr(x, "spec")$fields # the instance's own spec, never a name lookup
    return(lapply(
      stats::setNames(nm = .nm(fs)),
      function(f) .json_ready(.subset2(x, f), fs[[f]])
    ))
  }
  if (.is_s7_object(x)) {
    fs <- .s7_fields(.s7_class_of(x))
    return(lapply(
      stats::setNames(nm = .nm(fs)),
      function(f) .json_ready(S7::prop(x, f), fs[[f]])
    ))
  }
  if (is.data.frame(x)) return(x)
  if (is.list(x)) {
    keys <- if (is.null(s)) NULL else s$keys
    if (!is.null(keys))
      return(lapply(
        stats::setNames(nm = names(x)),
        function(k) .json_ready(x[[k]], keys[[k]])
      ))
    elt <- .list_elt_type(s)
    return(lapply(x, function(e) .json_ready(e, elt)))
  }
  if (is.atomic(x) && length(x) == 1 && !is.null(s) && !isTRUE(s$scalar))
    return(I(x))
  x
}

#' Get the element type when a list type has one.
#' @noRd
#' @examples
#' rdantic:::.list_elt_type(rdantic:::.spec(list_of(int[1])))
.list_elt_type <- function(s) {
  if (is.null(s)) return(NULL)
  if (!is.null(s$elt)) return(s$elt)
  if (!is.null(s$members))
    for (m in s$members) if (!is.null(.spec(m)$elt)) return(.spec(m)$elt)
  NULL
}

#' Parse JSON and validate it
#'
#' JSON arrays become R vectors; arrays of objects can be parsed by a frame
#' type as data frames.
#'
#' @param t A type or value accepted by [as_type()].
#' @param txt JSON text or input accepted by [jsonlite::fromJSON()].
#' @return The validated value.
#' @export
#' @seealso [to_json()], [from_list()], [try_parse()]
#' @examples
#' Reading <- struct("Reading", station = chr[1], celsius = num[1])
#' from_json(Reading, '{"station": "KOA", "celsius": 21.5}')
#' from_json(map_of(int[1]), '{"cpu": 4, "memory": 16}')
#' try(from_json(Reading, '{"station": ["a", "b"], "celsius": 21.5}'))
from_json <- function(t, txt) {
  .need_jsonlite()
  .entry(
    parse_as(t, jsonlite::fromJSON(txt, simplifyVector = FALSE)),
    parsing = TRUE
  )
}
