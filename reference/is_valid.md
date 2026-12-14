# Test whether a value satisfies a type

Test whether a value satisfies a type

## Usage

``` r
is_valid(t, x)
```

## Arguments

- t:

  A type or value accepted by
  [`as_type()`](https://davzim.github.io/rdantic/reference/as_type.md).

- x:

  Value to test.

## Value

`TRUE` or `FALSE`.

## Examples

``` r
is_valid(int[1], 3)
#> [1] TRUE
is_valid(int[1], 3.5)
#> [1] FALSE
```
