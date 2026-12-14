# Type for a typed function signature

Matches the declared argument names, types, defaults, and return type.

## Usage

``` r
fn_type(...)
```

## Arguments

- ...:

  Named argument types and an optional `~ type` return declaration.

## Value

A type.

## Examples

``` r
# a function with the same signature passes
mapper <- fn_type(x = int[1], ~ int[1])
inc <- fn(x = int[1], ~ int[1], { x + 1L })
mapper(inc)
#> <fn> (x: int[1]) -> int[1]

# argument types, names and return type must all match
try(mapper(fn(x = num[1], ~ num[1], { x + 1 })))
#> Error : 1 validation problem in <fn> (x: int[1]) -> int[1]
#>   <value>  expected <fn> (x: int[1]) -> int[1], got <fn> (x: num[1]) -> num[1]
try(mapper(fn(y = int[1], ~ int[1], { y })))
#> Error : 1 validation problem in <fn> (x: int[1]) -> int[1]
#>   <value>  expected <fn> (x: int[1]) -> int[1], got <fn> (y: int[1]) -> int[1]
try(mapper(fn(x = int[1], ~ chr[1], { "a" })))
#> Error : 1 validation problem in <fn> (x: int[1]) -> int[1]
#>   <value>  expected <fn> (x: int[1]) -> int[1], got <fn> (x: int[1]) -> chr[1]

# extra arguments and plain functions fail
try(mapper(fn(x = int[1], z = int[1], ~ int[1], { x })))
#> Error : 1 validation problem in <fn> (x: int[1]) -> int[1]
#>   <value>  expected <fn> (x: int[1]) -> int[1], got <fn> (x: int[1], z: int[1]) -> int[1]
try(mapper(function(x) x))
#> Error : 1 validation problem in <fn> (x: int[1]) -> int[1]
#>   <value>  expected <fn> (x: int[1]) -> int[1], got function[1]

# defaults are part of the signature
with_default <- fn_type(x = int[1] %default% 0L, ~ int[1])
try(with_default(inc))
#> Error : 1 validation problem in <fn> (x: int[1] = 0L) -> int[1]
#>   <value>  expected <fn> (x: int[1] = 0L) -> int[1], got <fn> (x: int[1]) -> int[1]

# without `~ type` the return type is anything
fn_type(x = int[1])(fn(x = int[1], { x }))
#> <fn> (x: int[1]) -> anything

# as an argument type, to check a callback
apply_one <- fn(f = fn_type(x = int[1], ~ int[1]), ~ int[1], { f(1L) })
apply_one(inc)
#> [1] 2
try(apply_one(fn(x = num[1], ~ num[1], { x })))
#> Error : 1 validation problem in apply_one()
#>   f  expected <fn> (x: int[1]) -> int[1], got <fn> (x: num[1]) -> num[1]
```
