# Set a type's default value

The default is validated when assigned. It is used when a field or
argument is omitted.

## Usage

``` r
t %default% value
```

## Arguments

- t:

  A type or value accepted by
  [`as_type()`](https://davzim.github.io/rdantic/reference/as_type.md).

- value:

  Default value.

## Value

A type carrying the default.

## Examples

``` r
role <- one_of("admin", "user") %default% "user"
role
#> <type> one_of("admin", "user")  (default: "user")
try(int[1] %default% "three")
#> Error : 1 validation problem in int[1]
#>   <value>  expected int[1], got chr[1] "three"  -- strings are never parsed implicitly
```
