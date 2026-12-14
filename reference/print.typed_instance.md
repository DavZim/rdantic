# Print an instance

Print an instance

## Usage

``` r
# S3 method for class 'typed_instance'
print(x, ..., max_level = Inf)
```

## Arguments

- x:

  An instance.

- ...:

  Ignored.

- max_level:

  Maximum nesting depth to expand. The root is level 1, so `1`
  summarizes nested values; the default, `Inf`, expands all levels.

## Value

`x`, invisibly.

## Examples

``` r
Box <- struct("Box", label = chr[1], items = list_of(chr[1]))
print(Box(label = "tools", items = list("hammer", "nail")))
#> <Box>
#>   label : "tools"
#>   items : <list of 2>
#>       [[1]] : "hammer"
#>       [[2]] : "nail"
#> 
```
