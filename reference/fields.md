# Get struct field names

Get struct field names

## Usage

``` r
fields(x)
```

## Arguments

- x:

  A struct, instance, S7 class or object, or a value accepted by
  [`as_type()`](https://davzim.github.io/rdantic/reference/as_type.md).

## Value

Field names in declaration order.

## Examples

``` r
Point <- struct("Point", x = num[1], y = num[1])
fields(Point)
#> [1] "x" "y"
```
