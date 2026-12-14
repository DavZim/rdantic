# Get a type's JSON Schema

Get a type's JSON Schema

## Usage

``` r
schema(t)
```

## Arguments

- t:

  A type or value accepted by
  [`as_type()`](https://davzim.github.io/rdantic/reference/as_type.md).

## Value

A JSON Schema fragment as a list.

## Examples

``` r
schema(int[1])
#> $type
#> [1] "integer"
#> 
```
