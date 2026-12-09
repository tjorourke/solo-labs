# Creates the databases, roles and schemas once. The connection Secrets from 04c mark it done,
# because the generated passwords exist only in those Secrets.
if kubectl get secret kagent-postgres-owner -n kagent >/dev/null 2>&1; then
  echo "Databases already prepared"; DB_READY=1
else
  DB_READY=0
  export KAGENT_OWNER_PASSWORD=$(openssl rand -base64 24 | tr -d '/+=')
  export KAGENT_READWRITE_PASSWORD=$(openssl rand -base64 24 | tr -d '/+=')
  export SUBSTRATE_OWNER_PASSWORD=$(openssl rand -base64 24 | tr -d '/+=')
  export SUBSTRATE_READWRITE_PASSWORD=$(openssl rand -base64 24 | tr -d '/+=')

  kubectl exec -i -n postgres postgres-0 -- psql -U postgres -v ON_ERROR_STOP=1 \
    -v kagent_owner_password="$KAGENT_OWNER_PASSWORD" \
    -v kagent_readwrite_password="$KAGENT_READWRITE_PASSWORD" \
    -v substrate_owner_password="$SUBSTRATE_OWNER_PASSWORD" \
    -v substrate_readwrite_password="$SUBSTRATE_READWRITE_PASSWORD" < yaml/databases.sql
fi
