# Code comments

When a comment belongs in code, for writing code and for reviewing it. It covers production code and tests, in every stack.

## The rule

Code is written without comments. What a comment would say goes into the names of methods, variables, types and tests, and a comment is left only for what no name can carry. Most changes add none.

Two kinds of comment have a place:

1. **The description of an API**, for a caller who does not read the implementation: a documentation comment (`/// <summary>` in .NET, JSDoc/TSDoc, Javadoc, a docstring) on an endpoint, a request or response contract, a library's public type, or an interface used across the codebase. It says what the caller needs and the signature does not show: units, limits, what an empty value means, what is thrown. One that repeats the name (`Gets the user` on `GetUser`) is left out, and so is one on a private or internal member of a feature.
2. **A reason the code cannot show**, where a competent reader would otherwise "fix" the line and break it: a workaround for a defect or a surprising behaviour of a library, a database or an external system, a legal rule, a deliberate choice that looks like a mistake. One line, two at most, beside the line it protects.

   An algorithm or a calculation whose correctness does not show in the code may take a few lines, once, above the method, preferably with an example of the values. This is rare: handlers, queries, mappings and tests do not qualify. When the explanation grows into a paragraph, simplify the design first.

Before writing the second kind, try the code first:

- name the step: extract a method or a variable whose name is the sentence you were about to write;
- name the condition: `isFirstSaleOfYear` instead of a remark above the `if`;
- put the reason in the text of the exception or of the assertion, where it is also seen when it matters;
- make the wrong use impossible: a type, a constraint, a required parameter.

A comment that is still needed after that is the exception this rule allows.

## Where the rest goes

An agent has the whole reasoning at hand while it writes, and tends to leave it in the code. It belongs where people look for it:

| What the comment would say | Where it goes |
|---|---|
| what the next lines do | the name of an extracted method or variable |
| why this solution and not another, what it was before | the commit message |
| a decision that holds for a whole area | an architecture decision record or the project's business rules |
| the same remark above several classes | one place: the shared type or interface they use |
| the scenario or criterion a test covers | the test's name |
| how the test is built | the names of the helper methods it calls |
| a ticket, plan or feature number; "until X is done" | the ticket, the commit message |
| `TODO` | a ticket in the backlog |
| old code, commented out | nowhere; version control keeps it |

```csharp
// Before
// Without filters the deleted attachments are left out by hand.
List<Attachment> attachments = shipment.Attachments.Where(a => a.DeletedAt == null).ToList();

// After
List<Attachment> notDeletedAttachments = shipment.Attachments.Where(a => a.DeletedAt == null).ToList();
```

A comment that stays, because the hint looks removable and nothing in the code says what breaks without it:

```csharp
// HOLDLOCK: without it two requests can both miss the row and both insert it.
```

## Existing comments

Many comments in the surrounding code are not a style to follow. Leave the existing ones as they are, except on lines the change rewrites: there a comment that is no longer true, or no longer needed, goes with the old code.

## Before a commit

Read the comments the change adds and take out every one that is neither of the two kinds. For languages with `//` and `/* */`:

```bash
git diff --cached -U0 | grep -E '^\+\s*(//|/\*|\*)|^\+.*[;{},)]\s*//'
```

Comments in generated files, such as migrations, stay.

## Reviewing

Comments the diff adds outside the two kinds are a finding on the diff. Write it once for the pull request, not once per comment: name the lines, and for each say the name or the place that replaces it. It does not block the merge by itself. A comment that contradicts the code is a finding of its own.

## Sources

The books and guides agree that clearer code comes before a comment, and that what remains for a comment is the reason. How few are left is a choice, and this rule chooses the strict end.

- Martin Fowler, Kent Beck, *Refactoring*, 2nd edition (2018), chapter 3, [the smell "Comments"](https://www.informit.com/articles/article.aspx?p=2952392&seqNum=24): "When you feel the need to write a comment, first try to refactor the code so that any comment becomes superfluous." A comment is still good for why something was done.
- Robert C. Martin, *Clean Code* (2008), chapter 4 "Comments": "The proper use of comments is to compensate for our failure to express ourselves in code."
- Brian Kernighan, P. J. Plauger, *The Elements of Programming Style*, 2nd edition (1978), [summary of rules](https://www.miketaylor.org.uk/tmp/eops-rules.html): "Don't comment bad code - rewrite it." and "Don't over-comment."
- Kevlin Henney, [Comment Only What The Code Cannot Say](https://accu.org/journals/overload/28/157/henney_2796/) (*Overload* 157, 2020): "Instead of compensating for poor variable, method, class, or test names, rename them."
- Google, [What to look for in a code review](https://google.github.io/eng-practices/review/reviewer/looking-for.html), "Comments": "If the code isn't clear enough to explain itself, then the code should be made simpler." Documentation of classes, modules and functions is treated separately, as here.
- Microsoft, [XML documentation comments](https://learn.microsoft.com/en-us/dotnet/csharp/language-reference/xmldoc/): structured comments "that produce API documentation". Microsoft's [coding conventions](https://learn.microsoft.com/en-us/dotnet/csharp/fundamentals/coding-style/coding-conventions) ask for them on all public members; this rule asks for them only where the API has callers who need them, since in an application most public members are public only for the framework.
- The other side: John Ousterhout, *A Philosophy of Software Design*, holds that comments "add enormous value to software"; his [debate with Robert C. Martin](https://github.com/johnousterhout/aposd-vs-clean-code) (2024–2025) has both positions. Two of his cases are in the rule: describing an interface to its callers is the first kind above, and explaining why an algorithm is correct is the rare longer comment of the second.
