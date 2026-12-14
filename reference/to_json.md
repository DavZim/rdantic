# Convert a value to JSON

Declared scalar types such as `int[1]` become JSON scalars. Other
vectors become arrays, including vectors of length one.

## Usage

``` r
to_json(x, pretty = TRUE, ...)
```

## Arguments

- x:

  An instance, schema, or value accepted by jsonlite.

- pretty:

  Whether to indent the JSON.

- ...:

  Passed to
  [`jsonlite::toJSON()`](https://rdrr.io/pkg/jsonlite/man/fromJSON.html).

## Value

A `json` string.

## See also

[`from_json()`](https://davzim.github.io/rdantic/reference/from_json.md),
[`schema()`](https://davzim.github.io/rdantic/reference/schema.md)

## Examples

``` r
Tags <- struct("Tags", id = int[1], tags = chr)
to_json(Tags(id = 3, tags = "r")) # tags is ["r"], not "r"
#> {
#>   "id": 3,
#>   "tags": ["r"]
#> } 
to_json(Tags(id = 3, tags = c("r", "s")))
#> {
#>   "id": 3,
#>   "tags": ["r", "s"]
#> } 
```
