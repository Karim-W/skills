---
name: always-clean-up-after-yourself
description: Removes everything you created while working that the user didn't ask to keep (scratch files, temp folders, build output, downloads, containers, images, volumes, background processes, extra worktrees and branches). Tracks each one as it's made and deletes exactly those, never by pattern. Use during any work that creates files, folders, build output, containers or processes, and at the end of every task.
---

# Always clean up after yourself

Leftovers from your work fill the user's disk and pollute their machine and containers. Leave things as you found them, plus only what the user asked for.

## While working

1. **Keep a list** of everything you create that the user didn't ask to keep, as you create it, with its exact path or ID. Write the list to a file in your scratch folder (`cleanup-list.md`), not only in your head, so it survives a context reset; after a reset, read it back first. The list covers:
   - files and folders (scratch files, temp folders, copies, downloads);
   - build output and generated files;
   - containers, images, volumes and networks;
   - background processes and servers;
   - git worktrees, branches and stashes.
2. **Put scratch work in one place**, outside the project when you can (the session's scratch folder if there is one).
3. **Tag containers you start** with a label (for example `--label made-by=claude`), so you can find exactly those later.

## At the end of every task

1. **Delete exactly what's on your list**, by exact path, process ID or container ID. Then delete the list file.
2. **Build caches in the user's own project** (a compiler's output folder, installed packages): ask once per project whether to keep or delete them. Deleting means the next build is slow. Remember the answer for this project.
3. **Report in one line** what you removed and what you kept, and why.

## Never

- Never delete by pattern ("all temp files", `rm -rf *.tmp`, `docker system prune`). Only exact items on your list.
- Never delete anything that existed before you started, or that the user made.
- Never delete something the user is still using (a running server they asked for, output they asked to keep).
- Not sure if something is yours or still needed → ask, don't delete.
