### Quick Install (One‑liner)

```bash
curl -fsSL https://raw.githubusercontent.com/siminsadanandan/shell-config/main/bash_aliases \
  -o ~/.bash_aliases.tmp \
  && mv ~/.bash_aliases ~/.bash_aliases.bak 2>/dev/null || true \
  && mv ~/.bash_aliases.tmp ~/.bash_aliases \
  && source ~/.bashrc
```
