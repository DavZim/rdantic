# Create a type

A type validates values when called and stores its schema and other
metadata.

## Usage

``` r
new_type(name, validate, schema = function() list(), ...)
```

## Arguments

- name:

  Type name used in messages.

- validate:

  `function(x, path)` returning a value or a
  [`problem()`](https://davzim.github.io/rdantic/reference/problem.md)
  result.

- schema:

  `function()` returning a JSON Schema fragment.

- ...:

  Extra entries stored in the type spec.

## Value

An object of class `type`.

## Examples

``` r
# validate returns the value, or a problem() to reject it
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

# the type works in structs, where path points to the field
Slot <- struct("Slot", n = even)
try(Slot(n = 3))
#> Error : 1 validation problem in Slot
#>   $n  expected even, got num[1]  -- odd

# schema is optional, but shows up in schema()
even2 <- new_type(
  "even",
  function(x, path) x,
  schema = function() list(type = "integer", multipleOf = 2)
)
schema(even2)
#> $type
#> [1] "integer"
#> 
#> $multipleOf
#> [1] 2
#> 
```
