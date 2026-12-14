# Report a validation problem

Use it inside the `validate` function of
[`new_type()`](https://davzim.github.io/rdantic/reference/new_type.md)
to say that a value is not allowed. rdantic adds the problem to the
error message, including the path.

## Usage

``` r
problem(path, expected, got, hint = NULL)
```

## Arguments

- path:

  Where the value sits, as given to `validate`.

- expected:

  What was expected, e.g. `"even"`.

- got:

  What was found, e.g. `type_of(x)`.

- hint:

  Optional extra text shown after the message.

## Value

A problem, to be returned from `validate`.

## See also

[`new_type()`](https://davzim.github.io/rdantic/reference/new_type.md),
[`type_of()`](https://davzim.github.io/rdantic/reference/type_of.md)

## Examples

``` r
problem("$id", "int[1]", "chr[1]", "use a number")
#> [[1]]
#> [[1]]$path
#> [1] "$id"
#> 
#> [[1]]$expected
#> [1] "int[1]"
#> 
#> [[1]]$got
#> [1] "chr[1]"
#> 
#> [[1]]$hint
#> [1] "use a number"
#> 
#> 
#> attr(,"class")
#> [1] "typed_problems"

# return it from a validator to reject a value
even <- new_type("even", function(x, path) {
  if (!is.numeric(x)) return(problem(path, "even", type_of(x)))
  if (any(x %% 2 != 0)) return(problem(path, "even", type_of(x), "odd"))
  x
})
even(c(2, 4))
#> [1] 2 4
try(even(3))
#> Error : 1 validation problem in even
#>   <value>  expected even, got num[1]  -- odd
try(even("a"))
#> Error : 1 validation problem in even
#>   <value>  expected even, got chr[1]
```
