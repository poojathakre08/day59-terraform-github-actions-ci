# DevOps Winter Arc — Day 59: Terraform CI with GitHub Actions

## 🏗️ Architecture Diagram

![Architecture Diagram](screenshots/architecture-diagram.png)

---

## 🎯 Lab Overview & Objectives
This zero-cost, credential-free CI/CD lab automates Terraform infrastructure code checks using **GitHub Actions** on every `push` and `pull_request` to `main`, without deploying cloud resources or running `terraform apply`.

### Key Learning Objectives:
- **CI/CD for Infrastructure as Code (IaC):** Automate formatting, initialization, validation, and planning before changes reach `main`.
- **GitHub Actions Anatomy:** Understand workflows, triggers (`push`, `pull_request`), jobs, steps, and runners (`ubuntu-latest`).
- **Branch Protection & Merge Gates:** Require pull requests and passing `terraform-check` status checks before merging into `main`.
- **Pipeline Security & Least Privilege:** Scope `GITHUB_TOKEN` to `contents: read`, avoid committing state files or secrets, and keep `terraform apply` out of unapproved PR checks.

---

## 📂 Project Structure

```text
day59-terraform-github-actions-ci/
├── .github/
│   └── workflows/
│       └── terraform-ci.yml         # GitHub Actions Terraform CI workflow
├── main.tf                          # Terraform configuration used for fmt/init/validate/plan
├── screenshots/
│   ├── architecture-diagram.png
│   ├── 01_successful_actions_run.png
│   ├── 02_failed_run.png
│   ├── 03_corrected_passing_run.png
│   └── 04_pull_request_ci_check.png
└── README.md
```

---

## ⚙️ GitHub Actions Workflow (`.github/workflows/terraform-ci.yml`)

```yaml
name: Terraform CI

on:
  push:
    branches: [ "main" ]
  pull_request:
    branches: [ "main" ]

permissions:
  contents: read

jobs:
  terraform-check:
    runs-on: ubuntu-latest
    # Uncomment if your Terraform files live in a subfolder (e.g., ./infra)
    # defaults:
    #   run:
    #     working-directory: ./infra

    steps:
      - name: Checkout Code
        uses: actions/checkout@v4

      - name: Setup Terraform
        uses: hashicorp/setup-terraform@v3

      - name: Format Check
        run: terraform fmt -check -recursive

      - name: Initialize
        run: terraform init -backend=false

      - name: Validate
        run: terraform validate

      - name: Plan
        run: terraform plan -input=false -lock=false
```

---

## 🚀 Step-by-Step Execution

### 1. Create Repository, Commit, and Push to `main`
Create the repository on GitHub first, then initialize Git locally, commit your files, and push to `main`:

```bash
git init
git branch -M main
git remote add origin https://github.com/<your-username>/day59-terraform-github-actions-ci.git

git add .
git commit -m "Add Terraform CI workflow"
git push -u origin main
```

Go to **Actions** on GitHub, open the **Terraform CI** run, and verify that all steps complete with green checkmarks (**Screenshot #1**).

---

### 2. Configure Branch Protection & Merge Gate on `main`
1. In your GitHub repository, go to **Settings** → **Rulesets** → **New branch ruleset** (or **Branches** for a classic branch protection rule).
2. Name the ruleset (for example, `Protect main branch`) and set **Enforcement status** to **Active**.
3. Target `main` (or the default branch) under **Branch targeting criteria**.
4. Enable **Require a pull request before merging** (set required approvals to `0` if merging your own PRs solo).
5. Enable **Require status checks to pass**, search for and select **`terraform-check`**, and save the ruleset.

With this merge gate active, direct pushes to `main` are blocked and Pull Requests cannot be merged until `terraform-check` passes with a green status check.

---

### 3. Test Failure, Recovery, and Pull Request Merge Gate
1. Create a test branch and introduce a formatting or configuration error:

   ```bash
   git checkout -b test-ci-failure
   ```

   Commit and push the change:

   ```bash
   git add .
   git commit -m "Test failing Terraform check"
   git push -u origin test-ci-failure
   ```

2. Open a **Pull Request** from `test-ci-failure` into `main`. Confirm the workflow fails and merging is blocked (**Screenshot #2**).
3. Fix the formatting or configuration issue locally and push again:

   ```bash
   terraform fmt -recursive
   git add .
   git commit -m "Fix Terraform formatting"
   git push
   ```

4. Confirm the workflow re-runs and passes (**Screenshot #3**), and verify the green check and unlocked merge state on the Pull Request (**Screenshot #4**). Once verified, merge the PR and sync `main`:

   ```bash
   git checkout main
   git pull origin main
   git branch -d test-ci-failure
   ```

---

## 🔄 Workflow Breakdown & Why `terraform apply` Is Omitted

| Component / Step | Configuration / Command | Role in the Pipeline |
| :--- | :--- | :--- |
| **Triggers** | `on: push` & `pull_request` (`main`) | Runs checks on PRs before merge and on commits to `main`. |
| **Permissions** | `permissions: contents: read` | Follows least privilege by limiting `GITHUB_TOKEN` to read access. |
| **Runner** | `runs-on: ubuntu-latest` | Executes the job on a fresh GitHub-hosted Ubuntu virtual machine. |
| **Job** | `terraform-check` | Groups the sequential Terraform checks and serves as the required PR status check. |
| **Checkout** | `actions/checkout@v4` | Checks out the repository source code onto the runner. |
| **Setup Terraform** | `hashicorp/setup-terraform@v3` | Installs the Terraform CLI in the runner environment. |
| **Format** | `terraform fmt -check -recursive` | Checks formatting without modifying files and fails if formatting is off. |
| **Initialize** | `terraform init -backend=false` | Initializes providers/modules without connecting to a remote state backend. |
| **Validate** | `terraform validate` | Validates syntax and internal configuration consistency. |
| **Plan** | `terraform plan -input=false -lock=false` | Generates an execution plan non-interactively without state locking. |

**Why this workflow does not run `terraform apply`:** Running `terraform apply` automatically in CI—especially on pull requests—risks unintended cloud changes, state contention, unexpected costs, and bypassing human review. Production deployments should use a separate workflow with protected environments, manual approval gates, and short-lived credentials (such as OIDC).

---

## 🛡️ Cost & Safety Note
This pipeline validates and plans Terraform configurations only; it creates no cloud resources and requires no cloud credentials. Never commit state files (`.tfstate`), sensitive `.tfvars` files, or secrets to your repository, and pin actions to reviewed versions or immutable commit SHAs in production.

---

## 🎤 Interview Questions & Answers

1. **What is CI/CD for IaC?**  
   Applying continuous integration and continuous delivery practices to Infrastructure as Code so changes are version-controlled, automatically formatted, validated, and planned, and safely reviewed before deployment.

2. **What is a GitHub Actions workflow?**  
   An automated pipeline defined in a YAML file under `.github/workflows/` that runs jobs and steps on a runner when triggered by repository events.

3. **`push` vs `pull_request` triggers?**  
   `push` runs when commits are pushed to a matching branch, while `pull_request` runs on pull requests targeting that branch so checks can gate code before it is merged.

4. **Why run `fmt`, `validate`, and `plan` in CI?**  
   `fmt` enforces consistent formatting, `validate` checks syntax and configuration validity, and `plan` previews proposed infrastructure changes early to catch issues before review or apply.

5. **What does `terraform init -backend=false` do?**  
   It initializes the working directory and downloads required providers without configuring a remote state backend, allowing validation and planning without backend credentials or remote state access.

6. **Why avoid automatic `apply` on every pull request?**  
   Pull requests are proposed changes under review; auto-applying every PR risks accidental infrastructure changes or deletions, conflicting state operations, and unintended cloud spend.

7. **What are workflow permissions and secrets?**  
   Workflow `permissions` control the access scope granted to the workflow's `GITHUB_TOKEN` (such as `contents: read`), while `secrets` store sensitive values like tokens or credentials encrypted in GitHub for runtime use.

8. **What is branch protection?**  
   Repository rules (via branch rulesets or classic branch protection rules) that enforce guardrails on protected branches—such as requiring pull requests, blocking direct/force pushes, and requiring specific status checks to pass before merging.