# Create a map type

Accepts a named list with arbitrary keys. Each value is validated
against `t`.

## Usage

``` r
map_of(t)
```

## Arguments

- t:

  The value type.

## Value

A type.

## See also

[`list_of()`](https://davzim.github.io/rdantic/reference/list_of.md) for
arrays or fixed keys.

## Examples

``` r
# map_of() versus list_of(cpu = T, mem = T): any keys, or declared ones
more <- list(cpu = 4, mem = 16, gpu = 1)
map_of(int[1])(more)
#> $cpu
#> [1] 4
#> 
#> $mem
#> [1] 16
#> 
#> $gpu
#> [1] 1
#> 
list_of(cpu = int[1], mem = int[1])(more)
#> $cpu
#> [1] 4
#> 
#> $mem
#> [1] 16
#> 
try(list_of(cpu = int[1], mem = int[1])(list(cpu = 4)))
#> Error : 1 validation problem in list_of(cpu, mem)
#>   $mem  expected int[1], got <missing>
map_of(int[1])(list())
#> named list()

# any keys, one value type
budget <- map_of(int[1])
budget(list(cpu = 4, mem = 16))
#> $cpu
#> [1] 4
#> 
#> $mem
#> [1] 16
#> 
try(budget(list(cpu = 4, 16)))
#> Error : 1 validation problem in map_of(int[1])
#>   <value>  expected map_of(int[1]), got list[2]  -- every key must be named
try(budget(list(cpu = 4, mem = "lots")))
#> Error : 1 validation problem in map_of(int[1])
#>   $mem  expected int[1], got chr[1] "lots"  -- strings are never parsed implicitly

# any number of keys, including none
budget(list(cpu = 4, mem = 16, disk = 100, gpu = 1))
#> $cpu
#> [1] 4
#> 
#> $mem
#> [1] 16
#> 
#> $disk
#> [1] 100
#> 
#> $gpu
#> [1] 1
#> 
budget(list())
#> named list()

# every bad value is reported
try(budget(list(cpu = "a", mem = "b")))
#> Error : 2 validation problems in map_of(int[1])
#>   $cpu  expected int[1], got chr[1] "a"  -- strings are never parsed implicitly
#>   $mem  expected int[1], got chr[1] "b"  -- strings are never parsed implicitly

# the input must be a list
try(budget(c(cpu = 4, mem = 16)))
#> Error : 1 validation problem in map_of(int[1])
#>   <value>  expected map_of(int[1]), got num[2]
try(budget(NULL))
#> Error : 1 validation problem in map_of(int[1])
#>   <value>  expected map_of(int[1]), got NULL

# the value type can have a rule, or be a map itself
positive <- map_of(int[1][. > 0])
positive(list(cpu = 4, mem = 16))
#> $cpu
#> [1] 4
#> 
#> $mem
#> [1] 16
#> 
try(positive(list(cpu = 4, mem = 0)))
#> Error : 1 validation problem in map_of(int[1][. > 0])
#>   $mem  expected int[1][. > 0], got num[1] 0

nested <- map_of(map_of(int[1]))
nested(list(a = list(x = 1), b = list(y = 2)))
#> $a
#> $a$x
#> [1] 1
#> 
#> 
#> $b
#> $b$y
#> [1] 2
#> 
#> 
try(nested(list(a = list(x = "no"))))
#> Error : 1 validation problem in map_of(map_of(int[1]))
#>   $a$x  expected int[1], got chr[1] "no"  -- strings are never parsed implicitly
```
