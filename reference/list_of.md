# Create a list type

Use `list_of(T)` for an array of values. Use named arguments for a fixed
set of keys.

## Usage

``` r
list_of(..., .extra = c("ignore", "forbid"))
```

## Arguments

- ...:

  One element type, or named keys with their types.

- .extra:

  Whether undeclared keys are ignored (default) or rejected. Use
  `"forbid"` to get an error that names the unknown key.

## Value

A type.

## See also

[`map_of()`](https://davzim.github.io/rdantic/reference/map_of.md) for
arbitrary keys,
[`frame()`](https://davzim.github.io/rdantic/reference/frame.md) for
data frames,
[`struct()`](https://davzim.github.io/rdantic/reference/struct.md) for
records.

## Examples

``` r
# unnamed list, all elements the same type
tags <- list_of(chr[1])
tags(list("a", "b"))
#> [[1]]
#> [1] "a"
#> 
#> [[2]]
#> [1] "b"
#> 
try(tags(list("a", 2)))
#> Error : 1 validation problem in list_of(chr[1])
#>   [[2]]  expected chr[1], got num[1] 2
try(tags(list("a", c("a", "b"))))
#> Error : 1 validation problem in list_of(chr[1])
#>   [[2]]  expected chr[1], got chr[2]  -- length is 2, not 1

# fixed keys
limits <- list_of(cpu = int[1], mem = int[1])
limits(list(cpu = 4, mem = 16))
#> $cpu
#> [1] 4
#> 
#> $mem
#> [1] 16
#> 
try(limits(list(cpu = 4)))
#> Error : 1 validation problem in list_of(cpu, mem)
#>   $mem  expected int[1], got <missing>
try(limits(list(cpu = 4, mem = "lots")))
#> Error : 1 validation problem in list_of(cpu, mem)
#>   $mem  expected int[1], got chr[1] "lots"  -- strings are never parsed implicitly

# undeclared keys are dropped, or rejected with .extra = "forbid"
limits(list(cpu = 4, mem = 16, gpu = 10000))
#> $cpu
#> [1] 4
#> 
#> $mem
#> [1] 16
#> 
strict <- list_of(cpu = int[1], mem = int[1], .extra = "forbid")
try(strict(list(cpu = 4, mem = 16, gpu = 10000)))
#> Error : 1 validation problem in list_of(cpu, mem)
#>   $gpu  expected <no such field>, got num[1] 10000  -- did you mean `cpu`?

# a typo is dropped, so the real key is reported as missing
try(limits(list(cpu = 4, memm = 16)))
#> Error : 1 validation problem in list_of(cpu, mem)
#>   $mem  expected int[1], got <missing>
try(strict(list(cpu = 4, memm = 16)))
#> Error : 2 validation problems in list_of(cpu, mem)
#>   $memm  expected <no such field>, got num[1] 16  -- did you mean `mem`?
#>   $mem   expected int[1], got <missing>

# fixed keys versus map_of(): any keys, or exactly the declared ones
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
limits(more)
#> $cpu
#> [1] 4
#> 
#> $mem
#> [1] 16
#> 
try(limits(list(cpu = 4)))
#> Error : 1 validation problem in list_of(cpu, mem)
#>   $mem  expected int[1], got <missing>
map_of(int[1])(list())
#> named list()
```
