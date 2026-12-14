# Add a JSON Schema description

Sets the type's `description` field in
[`schema()`](https://davzim.github.io/rdantic/reference/schema.md).
Apply it after other type wrappers. `desc()` (or `%doc%`) describes a
single type, e.g. one field of a struct. To describe the fields of an
existing struct all at once, use
[`describe()`](https://davzim.github.io/rdantic/reference/describe.md).
When a struct is handed to an LLM, e.g. with
[`to_ellmer_type()`](https://davzim.github.io/rdantic/reference/to_ellmer_type.md),
the descriptions tell the model what to put in each field.

## Usage

``` r
desc(t, description)

t %doc% description
```

## Arguments

- t:

  A type or value accepted by
  [`as_type()`](https://davzim.github.io/rdantic/reference/as_type.md).

- description:

  One string.

## Value

A type carrying the description.

## See also

[`describe()`](https://davzim.github.io/rdantic/reference/describe.md)
to describe several fields of a struct at once.

## Examples

``` r
# operator form
age <- int[1][. > 0] %doc% "Age in years."
schema(age)$description
#> [1] "Age in years."

# function form, same result
age <- desc(int[1][. > 0], "Age in years.")
schema(age)$description
#> [1] "Age in years."

# the description appears in the schema of a struct field
Person <- struct(
  "Person",
  age = desc(
    int[1],
    paste(
      "Age in years.",
      "This is especially useful for long descriptions."
    )
  )
)
schema(Person)$properties$age$description
#> [1] "Age in years. This is especially useful for long descriptions."
```
