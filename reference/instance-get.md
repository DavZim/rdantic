# Read a field from an instance

Field names match exactly. For example, `x$nam` errors if the field is
`name`.

## Usage

``` r
# S3 method for class 'typed_instance'
x$name

# S3 method for class 'typed_instance'
x[[i, ...]]
```

## Arguments

- x:

  An instance.

- name, i:

  A field name or position.

- ...:

  Ignored.

## Value

The field value.

## Examples

``` r
Card <- struct("Card", holder = chr[1], number = chr[1])
cc <- Card(holder = "Ada", number = "4111")
cc$holder
#> [1] "Ada"
cc[["number"]]
#> [1] "4111"
try(cc$holdr)
#> Error : <Card> has no field `holdr` -- did you mean `holder`?
#>   fields: holder, number
```
