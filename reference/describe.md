# Add descriptions to a struct

Descriptions appear in
[`schema()`](https://davzim.github.io/rdantic/reference/schema.md). When
the struct is handed to an LLM (for example through
[`to_ellmer_type()`](https://davzim.github.io/rdantic/reference/to_ellmer_type.md)),
the descriptions are the prompt for each field: they tell the model what
to put there. `describe()` describes all fields of a struct at once; use
[`desc()`](https://davzim.github.io/rdantic/reference/desc.md) (or
`%doc%`) to describe a single type, e.g. when defining a field. Assign
the returned definition back to the struct name.

## Usage

``` r
describe(x, ..., . = NULL)
```

## Arguments

- x:

  A struct.

- ...:

  Named descriptions for fields in `x`.

- .:

  The struct description, or `NULL` to keep the current one.

## Value

A new struct definition.

## See also

[`desc()`](https://davzim.github.io/rdantic/reference/desc.md) for
describing a single type.

## Examples

``` r
User <- struct("DescribedUser", id = int[1], name = chr[1]) |>
  describe(. = "An account user.", id = "Stable identifier.")
schema(User)$description # "An account user."
#> [1] "An account user."
schema(User)$properties$id$description
#> [1] "Stable identifier."

# the same with desc(): one type at a time, while defining the struct
User2 <- struct(
  "DescribedUser2",
  .description = "An account user.",
  id = desc(int[1], "Stable identifier."),
  name = chr[1]
)
schema(User2)$properties$id$description
#> [1] "Stable identifier."
```
