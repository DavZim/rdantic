# Define a typed function

Give each argument a type, optionally declare the return type with
`~ T`, then provide the body. Arguments are checked and coerced, and the
result is checked.

## Usage

``` r
fn(...)
```

## Arguments

- ...:

  Named argument types, an optional `~ type` return declaration, and one
  unnamed body expression.

## Value

A function of class `typed_fn`.

## Details

A typed `...` is checked but not coerced. Set
`options(rdantic.check = FALSE)` to skip checks globally.

## See also

[primitives](https://davzim.github.io/rdantic/reference/primitives.md),
and `%default%` for argument defaults.

## Examples

``` r
# arguments: required, with a default, and a default overridden
greet <- fn(name = chr[1], greeting = chr[1] %default% "Hello", ~ chr[1], {
  paste0(greeting, ", ", name, "!")
})
greet("Ada")
#> [1] "Hello, Ada!"
greet("Ada", greeting = "Hi")
#> [1] "Hi, Ada!"

# bad input is rejected before the body runs
try(greet("Ada", 3))
#> Error : 1 validation problem in greet()
#>   greeting  expected chr[1], got num[1] 3
try(greet(c("Ada", "Bob")))
#> Error : 1 validation problem in greet()
#>   name  expected chr[1], got chr[2]  -- length is 2, not 1
try(greet(42))
#> Error : 1 validation problem in greet()
#>   name  expected chr[1], got num[1] 42
try(greet())
#> Error : 1 validation problem in greet()
#>   name  expected chr[1], got <missing>

# whole numbers are coerced to the declared type
half <- fn(x = int[1], ~ int[1], { x / 2 })
half(4)
#> [1] 2
try(half(3))
#> Error : 1 validation problem in half()
#>   <return>  expected int[1], got num[1] 1.5  -- not a whole number

# the return value is checked too
broken <- fn(x = num[1], ~ chr[1], { x * 2 })
try(broken(21))
#> Error : 1 validation problem in broken()
#>   <return>  expected chr[1], got num[1] 42

# optional arguments
label <- fn(x = int[1] | NULL, ~ chr[1], {
  if (is.null(x)) "none" else as.character(x)
})
label(NULL)
#> [1] "none"
label(3)
#> [1] "3"

# a typed `...` checks every value
total <- fn(... = num, ~ num[1], { sum(...) })
total(1, 2, 3)
#> [1] 6
try(total(1, "a"))
#> Error : 1 validation problem in total()
#>   ..2  expected num, got chr[1] "a"  -- strings are never parsed implicitly

# body() is the checking code, fn_body() is the code you wrote
fn_body(greet)
#> {
#>     paste0(greeting, ", ", name, "!")
#> }

# checks can be turned off globally
options(rdantic.check = FALSE)
greet(42)
#> [1] "Hello, 42!"
options(rdantic.check = TRUE)
```
