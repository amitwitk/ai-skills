### GitLab Project Detection

**Never hardcode the GitLab project path.** Detect it dynamically from the git remote:

```bash
# Get the URL-encoded project path from the git remote
PROJECT_PATH=$(git remote get-url origin | sed 's|.*gitlab\.[^/:]*/||; s|\.git$||' | sed 's|/|%2F|g')
```

Then use it in `glab api` calls:

```bash
glab api "projects/$PROJECT_PATH/merge_requests/<MR_ID>"
```

If the remote URL cannot be parsed, ask the user for the GitLab project path instead of guessing.
