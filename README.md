# poc-githubactions-infra

Terraform del POC **GitHub Actions + Azure** (Pay-as-you-go, SKUs baratos).

Provisiona:

| Recurso | Default |
|---------|---------|
| Resource Group | `rg-pocghactions-dev` |
| App Service Plan | **F1** (gratis, Windows) en **westus2** |
| Web App BE | `app-pocghactions-dev-be` (.NET 8) |
| Web App FE | `app-pocghactions-dev-fe` (Blazor / .NET 8) |
| Storage + container `templates` | Standard LRS |

Apps (deploy de código en sus propios repos):

- [poc-githubactions-be](https://github.com/rrchcr8/poc-githubactions-be)
- [poc-githubactions-fe](https://github.com/rrchcr8/poc-githubactions-fe)

## Remote state + Actions (plan / apply / destroy)

Sí: desde GitHub Actions podés correr el equivalente a tus jobs de Jenkins de infra.

```text
bootstrap (una vez) → state en Storage
       ↓
Actions: init → plan | apply | destroy
```

### 1. Bootstrap del Storage de state (una vez, a mano)

**No** va dentro del mismo Terraform del POC (si haces destroy del POC no querés borrar el state).

```bash
az login
az account set --subscription "<payg-subscription-id>"
bash scripts/bootstrap-tfstate.sh
```

Crea `rg-poc-tfstate` + `stpocghactionstf01` + container `tfstate` (nombres en `versions.tf`).

### 2. Migrar el state local → remoto

```bash
cd poc-githubactions-infra
terraform init -migrate-state
# Confirmá yes para copiar terraform.tfstate al blob
```

### 3. Identidad para Actions (OIDC)

En Azure (cuenta PayG), una vez:

```bash
# App registration
az ad app create --display-name "github-poc-terraform" --query appId -o tsv
# Anotá CLIENT_ID (appId)

az ad sp create --id <CLIENT_ID>

# Federated credential (ajustá OWNER al user/org de GitHub, ej. rrchcr8)
az ad app federated-credential create --id <CLIENT_ID> --parameters '{
  "name": "github-infra-main",
  "issuer": "https://token.actions.githubusercontent.com",
  "subject": "repo:OWNER/poc-githubactions-infra:ref:refs/heads/main",
  "audiences": ["api://AzureADTokenExchange"]
}'

# Rol sobre la subscription (o solo el RG del POC)
az role assignment create \
  --assignee <CLIENT_ID> \
  --role Contributor \
  --scope /subscriptions/<SUBSCRIPTION_ID>
```

Secrets en el repo **infra** (Settings → Secrets → Actions):

| Secret | Valor |
|--------|--------|
| `AZURE_CLIENT_ID` | appId de la app registration |
| `AZURE_TENANT_ID` | Directory (tenant) ID |
| `AZURE_SUBSCRIPTION_ID` | ID de la suscripción PayG |

### 4. Disparar desde GitHub

**Actions** → **Terraform** → **Run workflow**:

| action | efecto |
|--------|--------|
| `plan` | `init` + `plan` (no cambia Azure) |
| `apply` | `init` + `plan` + `apply` |
| `destroy` | `init` + `destroy` (hay que escribir `destroy` en confirm) |

Eso es el símil del job Jenkins de infra. Los repos BE/FE siguen siendo solo deploy de código.

## Uso local (con remote state ya migrado)

```bash
cp terraform.tfvars.example terraform.tfvars   # si aún no existe
terraform init
terraform plan -var-file=terraform.tfvars
terraform apply
terraform destroy
```

## Costo

- POC apps **F1**: ~$0  
- Storage state + storage POC: centavos  
- No dejes `apply` con B1 sin destroy si no lo usás  

## Nota

El Storage `stpocghactionsdev` del POC **sí** lo borra `destroy`. El de state (`stpocghactionstf01`) **no**: vive en otro RG a propósito.
