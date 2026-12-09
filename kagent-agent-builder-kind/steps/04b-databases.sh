export KAGENT_OWNER_PASSWORD=$(openssl rand -base64 24 | tr -d '/+=')
export KAGENT_READWRITE_PASSWORD=$(openssl rand -base64 24 | tr -d '/+=')
export SUBSTRATE_OWNER_PASSWORD=$(openssl rand -base64 24 | tr -d '/+=')
export SUBSTRATE_READWRITE_PASSWORD=$(openssl rand -base64 24 | tr -d '/+=')

kubectl exec -i -n postgres postgres-0 -- psql -U postgres -v ON_ERROR_STOP=1 \
  -v kagent_owner_password="$KAGENT_OWNER_PASSWORD" \
  -v kagent_readwrite_password="$KAGENT_READWRITE_PASSWORD" \
  -v substrate_owner_password="$SUBSTRATE_OWNER_PASSWORD" \
  -v substrate_readwrite_password="$SUBSTRATE_READWRITE_PASSWORD" < yaml/databases.sql
