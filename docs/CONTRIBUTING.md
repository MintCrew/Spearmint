# Contributing to **Funkin': Spearmint**

Hey hey! Thank you so much for choosing to contribute to **Funkin': Spearmint**.

## Requesting an Issue / Pull Request
### Issues
Before submitting an issue, make sure it **isn't already submitted by somebody else**.

### Pull Requests
It is required that multiple changes must be split into **multiple pull requests** to avoid confusion.  

Make sure **all of the rules** listed below are being followed, because your request *won't* be accepted until they are.

## For Maintainers & Contributors
**Spearmint** follows a *really strict* codebase to ensure long-lasting code quality and readability.

Most engines usually develop a **messy codebase** overtime due to everybody writing code in their *own way and style*. None of that should happen here. All of the code must look **unified**, so it's easy to read, understand and update.

Any changes you make must follow all of the rules with **no exceptions**. This applies to *both* maintainers and people wanting to contribute through pull requests.

### 1. Formatting
- **1.1** Indentation with **4 spaces** is required.
- **1.2** Opening braces must go in their **own line**.
- **1.3** `if`, `for` and `while` statements that only have a body of *one line* must **not** get any braces.
- **1.4** Functions *always* get braces though, no matter how small they are.
- **1.5** Make sure to leave an **empty line** between each `case` in a `switch` statement.
- **1.6** Long lines can be **wrapped**, but function definitions must *always* stay on **one line**.
- **1.7** Code that looks like it belongs together must be **grouped** with an **empty line** separating them.

### 2. Variables and Functions
- **2.1** *Every* variable must have a **type** defined.
- **2.2** Any getters and setters must *always* stay **right below** their variable.
- **2.3** *Every* function must have a **return type** defined, even if it's just a `:Void`. Constructors skip that rule.

### 3. Naming
- **3.1** Classes must use the `PascalCase` naming convention, while variables and functions must use the `camelCase` one.
- **3.2** Any constants, enum values or final variables must be `UPPER_CASED`.

### 4. Imports
- **4.1** Full class paths in variable/function definitions are **not allowed**.
- **4.2** Make sure imports are **grouped** by their paths. Check the source code for more examples.

### 5. String and Callbacks
- **5.1** Use **"double quotes"**. **'Single quotes'** are *only* for strings with a variable inside it using string interpolation.
- **5.2** *Always* put **parentheses** in a callback's arguments, even if there's only one.

### 6. Documentation
- **6.1** *Every* written class, variable and function must get **JSDoc-style comments**. For VS Code users, just install the **CodeDox** extension. Getters, setters, empty contructors and enum values can be skipped though.
- **6.2** If your code is taken from or based on another project, always make sure to add a **`@see`** tag with a link to the original file it's based on.

### 7. Tracing
Traces come in **five levels** by default: `trace`, `info`, `warning`, `error` and `modding`. Always use the one that *suits your case best*. Learn how they work [here](../source/backend/Tracing.hx).

- **7.1** *Every* trace must have a **proper purpose** that actually helps with debugging.
- **7.2** If a trace is about something specific, like a *mod* or a *file*, it must **start** with its name or path in **[square brackets]**.
- **7.3** If a trace is caused by a non-fatal error, like one inside of a `catch`, it must **end** with the error itself in **(parentheses)**.

### 8. Commit Style
- **8.1** Make sure everything is commited **one at a time**. Multiple changes must be staged and commited *separately*.
- **8.2** Make sure you *properly* explain **what's being changed**, with a description added if the explanation is too long for a commit title.
- **8.3** Commit tags are **absolutely necesarry**. See how they work below.

```
[TAG] : Short description
```

| Tag | Usage |
| --- | --- |
| `[ADD]` | New Features |
| `[FIX]` | Bugfixes |
| `[CHANGE]` | Changes to how something works or where it's located |
| `[IMPROVE]` | Making an already existing feature better |
| `[REMOVE]` | Removed code or files |
| `[OPTIMIZE]` | Performance or memory optimizations |
| `[REFACTOR]` | Cleaner code that should still work the same |
| `[STYLE]` | Updates in the code's formatting |
| `[DEBUG]` | New or updated code that helps with debugging, like adding traces. |
| `[BUILD]` | Any changes in the project files that affect building the engine (for example `project.hxp` or `hmm.json`) |
| `[DOCS]` | New or updated documentation in the source files or guides |
| `[REVERT]` | Undoing a change |

### 9. Code Quality
- **9.1** Make sure any code you write is *clean and readable*. Anybody should be able to understand it **without** any thorough explanation.
- **9.2** Keep everything *simple*. The **simplest** solution that works properly is always most likely the best one.
- **9.3** Don't leave any **dead code**, like unused variables, commented out code or any temporary traces.
- **9.4** Don't do too many things in **one line** and don't put too many `if` and `for` statements *inside of each other*.
- **9.5** Short variables that are only used *once* must be **inlined**.

---

Make sure to also just **get familiar with the codebase and file structure** by reading the classes manually and understanding them. You're gonna need to follow it.
