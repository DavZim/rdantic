# Build a type from a predicate

Use this for validation rules not covered by the built-in types.

## Usage

``` r
type_from(name, test, coerce = NULL, json = "string", scalar = FALSE)
```

## Arguments

- name:

  Type name shown in errors.

- test:

  `function(x)` returning `TRUE` for accepted values.

- coerce:

  Optional conversion tried when validation fails.

- json:

  JSON Schema type name.

- scalar:

  Whether length-one values serialize as JSON scalars.

## Value

A type.

## Examples

``` r
# test: a function that returns TRUE for accepted values
is_hex <- function(x) is.character(x) && grepl("^#[0-9a-f]{6}$", x)
hex <- type_from("hex", is_hex)
hex("#00ff99")
#> [1] "#00ff99"
try(hex("green"))
#> Error : 1 validation problem in hex
#>   <value>  expected hex, got chr[1] "green"

# name is what shows up in error messages and printed types
positive <- type_from("positive", function(x) is.numeric(x) && all(x > 0))
positive
#> <type> positive
positive(c(1, 2))
#> [1] 1 2
try(positive(-1))
#> Error : 1 validation problem in positive
#>   <value>  expected positive, got num[1] -1

# coerce: tried when the test fails, the result must pass the test
percent <- type_from(
  "percent",
  function(x) is.double(x) && all(x >= 0 & x <= 100),
  coerce = as.double
)
percent(50L)
#> [1] 50
percent("50")
#> [1] 50
try(percent(150L))
#> Error : 1 validation problem in percent
#>   <value>  expected percent, got int[1] 150L

# coerce is skipped in strict mode
options(rdantic.strict = TRUE)
try(percent(50L))
#> Error : 1 validation problem in percent
#>   <value>  expected percent, got int[1] 50L
options(rdantic.strict = FALSE)

# json: the JSON Schema type
schema(percent)$type
#> [1] "string"
percent_json <- type_from(
  "percent",
  function(x) is.double(x) && all(x >= 0 & x <= 100),
  json = "number"
)
schema(percent_json)$type
#> [1] "number"

# scalar: length-one values are written as JSON scalars, not arrays
code <- type_from(
  "code",
  function(x) is.character(x) && length(x) == 1 && nchar(x) == 3,
  scalar = TRUE
)
codes <- type_from("codes", is.character)
Item <- struct("Item", code = code, codes = codes)
to_json(Item(code = "abc", codes = "abc"), pretty = FALSE)
#> {"code":"abc","codes":["abc"]} 
```
