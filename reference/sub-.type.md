# Set a type's length or add a constraint

Use `T[n]` for exactly `n` values and `T[expr]` for a predicate on `.`.

## Usage

``` r
# S3 method for class 'type'
x[i]
```

## Arguments

- x:

  A type.

- i:

  A length or an expression using `.`.

## Value

A type.

## Examples

``` r
int[1](3)
#> [1] 3
try(int[1](c(3, 4)))
#> Error : 1 validation problem in int[1]
#>   <value>  expected int[1], got num[2]  -- length is 2, not 1
num[. > 0](c(1, 2))
#> [1] 1 2
try(num[. > 0](c(1, -2)))
#> Error : 1 validation problem in num[. > 0]
#>   <value>  expected num[. > 0], got num[2]  -- fails at element 2

# `.` is the whole vector, so length(.) limits the length to a range
num[length(.) <= 3](c(1, 2))
#> [1] 1 2
try(num[length(.) <= 3](1:4))
#> Error : 1 validation problem in num[length(.) <= 3]
#>   <value>  expected num[length(.) <= 3], got int[4]

# conditions combine with & and |, and must hold for every element
num[. > 0 & . < 10](c(1, 9))
#> [1] 1 9
try(num[. > 0 & . < 10](c(1, 11)))
#> Error : 1 validation problem in num[. > 0 & . < 10]
#>   <value>  expected num[. > 0 & . < 10], got num[2]  -- fails at element 2

# | accepts values that meet either condition
num[. < 0 | . > 10](c(-1, 11))
#> [1] -1 11
try(num[. < 0 | . > 10](c(-1, 5)))
#> Error : 1 validation problem in num[. < 0 | . > 10]
#>   <value>  expected num[. < 0 | . > 10], got num[2]  -- fails at element 2

# chain a length and a rule, in any order
num[2][.^2 < 20](c(1, 4))
#> [1] 1 4
try(num[2][.^2 < 20](c(1, 5)))
#> Error : 1 validation problem in num[2][.^2 < 20]
#>   <value>  expected num[2][.^2 < 20], got num[2]  -- fails at element 2
try(num[2][.^2 < 20](1))
#> Error : 1 validation problem in num[2][.^2 < 20]
#>   <value>  expected num[2][.^2 < 20], got num[1] 1  -- length is 1, not 2
```
