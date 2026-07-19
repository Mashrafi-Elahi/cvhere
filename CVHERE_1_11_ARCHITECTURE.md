# CVHere 1.11 Target Architecture

This diagram describes the intended CVHere 1.11 local-first architecture. It is
a target boundary map, not a claim that every component is implemented.

```mermaid
flowchart TD
    UI["Flutter UI<br/>Builder · Templates · Score · Import"]
    WC["Workspace Controller<br/>autosave · history · selection"]
    RM["Versioned Resume Document<br/>canonical structured JSON"]
    LS["Local Services<br/>PDF · scoring · drafts · extraction"]
    PA["Platform Adapters<br/>web · Android · iOS · desktop"]

    UI --> WC
    WC <--> RM
    WC --> LS
    LS --> PA
```
