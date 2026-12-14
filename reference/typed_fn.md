# Type for any typed function

Accepts functions created by
[`fn()`](https://davzim.github.io/rdantic/reference/fn.md). Use
[`fn_type()`](https://davzim.github.io/rdantic/reference/fn_type.md) to
check a signature.

## Usage

``` r
typed_fn(x)
```

## Arguments

- x:

  A value to validate.

## Value

A type.

## Examples

``` r
# functions made by fn() pass
f <- fn(x = int[1], ~ int[1], { x })
typed_fn(f)
#> <fn> (x: int[1]) -> int[1]

# plain functions, base functions and other values fail
try(typed_fn(function(x) x))
#> Error : 1 validation problem in typed_fn
#>   <value>  expected typed_fn, got function[1]
try(typed_fn(mean))
#> Error : 1 validation problem in typed_fn
#>   <value>  expected typed_fn, got function[1]
try(typed_fn(1))
#> Error : 1 validation problem in typed_fn
#>   <value>  expected typed_fn, got num[1] 1
try(typed_fn(NULL))
#> Error : 1 validation problem in typed_fn
#>   <value>  expected typed_fn, got NULL

# as an argument type: only typed functions are accepted
apply_to <- fn(f = typed_fn, x = int[1], ~ int[1], { f(x) })
apply_to(f, 2)
#> [1] 2
try(apply_to(function(x) x, 2))
#> Error : 1 validation problem in apply_to()
#>   f  expected typed_fn, got function[1]

# optional callback
maybe <- fn(f = typed_fn | NULL, ~ chr[1], {
  if (is.null(f)) "none" else "set"
})
maybe(NULL)
#> [1] "none"
maybe(f)
#> [1] "set"
```
