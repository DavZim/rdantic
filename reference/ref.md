# Refer to a struct by name

Use a name to refer to a struct defined later or to itself. It resolves
on first use, then keeps that definition.

## Usage

``` r
ref(name, env = parent.frame())
```

## Arguments

- name:

  The struct name.

- env:

  Where to look for the variable. The default is the calling
  environment.

## Value

A type.

## Details

The name is looked up like a variable, starting where `ref()` was
written, so the struct must be assigned to a variable of the same name:
`Node <- struct("Node", ...)`. If no such variable is found, structs
defined elsewhere in the session are searched by name.

## See also

[`opt()`](https://davzim.github.io/rdantic/reference/opt.md) for the
nullable form, `ref(name) | NULL`.

## Examples

``` r
# a struct that contains itself: the name "Node" is not defined yet
# while the struct is being defined, so ref() looks it up later
Node <- struct("Node", value = int[1], next_ = opt("Node"))

# nested lists are parsed into nested Nodes
n <- Node(value = 1, next_ = list(value = 2, next_ = list(value = 3)))
class(n$next_)
#> [1] "Node"           "typed_instance"
n$next_$next_$value
#> [1] 3

# the check reaches every level, the path shows where it failed
try(Node(value = 1, next_ = list(value = 2, next_ = list(value = "x"))))
#> Error : 1 validation problem in Node
#>   $next_$next_$value  expected int[1], got chr[1] "x"  -- strings are never parsed implicitly

# ref() on its own is a type that points to a struct by name
ref("Node")(list(value = 5))
#> <Node>
#>   value : 5L
#>   next_ : NULL
#> 

# the lookup is local: this Node is not the one above
local({
  Node <- struct("Node", label = chr[1], nxt = opt("Node"))
  Node(label = "a", nxt = list(label = "b"))$nxt$label
})
#> [1] "b"
try(ref("Node")(list(value = "a")))
#> Error : 1 validation problem in Node
#>   $value  expected int[1], got chr[1] "a"  -- strings are never parsed implicitly

# lists of the same struct, e.g. a tree
Tree <- struct("Tree", label = chr[1], kids = list_of(ref("Tree")))
tree <- Tree(
  label = "root",
  kids = list(
    list(label = "a", kids = list()),
    list(label = "b", kids = list())
  )
)
length(tree$kids)
#> [1] 2
try(Tree(label = "root", kids = list(list(label = 1, kids = list()))))
#> Error : 1 validation problem in Tree
#>   $kids[[1]]$label  expected chr[1], got num[1] 1

# the name must exist when the type is first used
try(parse_as(ref("Unknown"), list()))
#> Error : unknown struct `Unknown`: assign it to a variable named `Unknown` with struct("Unknown", ...) before validating
```
