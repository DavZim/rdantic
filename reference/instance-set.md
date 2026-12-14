# Set a field on an instance

The new value is checked against the field type. Assignment returns a
new instance; it does not modify aliases of the original.

## Usage

``` r
# S3 method for class 'typed_instance'
x$name <- value

# S3 method for class 'typed_instance'
x[[i]] <- value

# S3 method for class 'typed_instance'
x[i] <- value
```

## Arguments

- x:

  An instance.

- name, i:

  A field name.

- value:

  The replacement value.

## Value

A new instance.

## Examples

``` r
Job <- struct("Job", state = one_of("queued", "done"))
j <- Job(state = "queued")
j$state <- "done"
j$state
#> [1] "done"
try(j$state <- "unknown")
#> Error : 1 validation problem in Job
#>   $state  expected one_of("queued", "done"), got chr[1] "unknown"
```
