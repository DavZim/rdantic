# Get the body of a typed function

[`body()`](https://rdrr.io/r/base/body.html) returns the code that does
the checking. `fn_body()` returns the expression you wrote.

## Usage

``` r
fn_body(f)
```

## Arguments

- f:

  A function created by
  [`fn()`](https://davzim.github.io/rdantic/reference/fn.md).

## Value

The body as a call.

## Examples

``` r
greet <- fn(name = chr[1], ~ chr[1], { paste0("Hello, ", name, "!") })
fn_body(greet)
#> {
#>     paste0("Hello, ", name, "!")
#> }

# the arguments and return type are available too
formals(greet)
#> $name
#> 
#> 
attr(greet, "ret")
#> <type> chr[1]
```
