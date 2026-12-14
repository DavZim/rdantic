# Convert a struct to an S7 class

The S7 properties validate and coerce through the struct's field types.
Retyping an inherited field flattens the S7 hierarchy with a warning.

## Usage

``` r
as_s7_class(x, .name = NULL)
```

## Arguments

- x:

  A struct or value accepted by
  [`as_type()`](https://davzim.github.io/rdantic/reference/as_type.md)
  that resolves to one.

- .name:

  The class name; defaults to the struct name.

## Value

An S7 class.

## See also

[`s7_struct()`](https://davzim.github.io/rdantic/reference/s7_struct.md),
[`s7_type()`](https://davzim.github.io/rdantic/reference/s7_type.md) for
the reverse conversion.

## Examples

``` r
if (requireNamespace("S7", quietly = TRUE)) {
  library(S7)
  Record <- struct("Record", id = int[1])
  S7Record <- as_s7_class(Record)
  record <- S7Record(id = 1)
  record@id
  try(record@id <- "bad")
}
#> Error : 1 validation problem in <Record>
#>   @id  expected int[1], got chr[1] "bad"  -- strings are never parsed implicitly
```
