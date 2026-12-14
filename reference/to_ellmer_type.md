# Convert a type or schema for ellmer

Makes every JSON Schema property required, as ellmer expects, without
changing the input schema.

## Usage

``` r
to_ellmer_type(x)
```

## Arguments

- x:

  An rdantic type or JSON Schema list from
  [`schema()`](https://davzim.github.io/rdantic/reference/schema.md).

## Value

An ellmer type.

## Examples

``` r
if (requireNamespace("ellmer", quietly = TRUE)) {
  # an rdantic struct as an ellmer type
  Maybe <- struct("Maybe", value = int[1] | NULL)
  to_ellmer_type(Maybe)
}
#> <ellmer::TypeJsonSchema>
#>  @ description: NULL
#>  @ required   : logi TRUE
#>  @ json       : List of 5
#>  .. $ type                : chr "object"
#>  .. $ title               : chr "Maybe"
#>  .. $ properties          :List of 1
#>  ..  ..$ value:List of 1
#>  ..  .. ..$ type:List of 2
#>  ..  .. .. ..$ : chr "integer"
#>  ..  .. .. ..$ : chr "null"
#>  .. $ required            :List of 1
#>  ..  ..$ : chr "value"
#>  .. $ additionalProperties: logi FALSE

if (FALSE) { # \dontrun{
# structured extraction: needs an API key, so it is not run here
library(ellmer)
Person <- struct("Person", name = chr[1], age = int[1][. >= 0])

chat <- chat_openai()
answer <- chat$chat_structured(
  "Ada Lovelace was 36 when she died.",
  type = to_ellmer_type(Person)
)

# validate the reply, then work with a typed object
person <- from_list(Person, answer)
person$age
} # }
```
