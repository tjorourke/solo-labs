if [ "${DB_READY:-0}" = 0 ]; then
  PG=postgres.postgres.svc.cluster.local:5432
  kubectl create secret generic kagent-postgres-owner -n kagent \
    --from-literal=ownerConnectionString="postgres://kagent_owner_user:${KAGENT_OWNER_PASSWORD}@${PG}/kagent"
  kubectl create secret generic kagent-postgres-readwrite -n kagent \
    --from-literal=readWriteConnectionString="postgres://kagent_readwrite_user:${KAGENT_READWRITE_PASSWORD}@${PG}/kagent"
  kubectl create secret generic substrate-postgres-owner -n ate-system \
    --from-literal=ownerConnectionString="postgres://substrate_owner_user:${SUBSTRATE_OWNER_PASSWORD}@${PG}/substrate"
  kubectl create secret generic substrate-postgres-readwrite -n ate-system \
    --from-literal=readWriteConnectionString="postgres://substrate_readwrite_user:${SUBSTRATE_READWRITE_PASSWORD}@${PG}/substrate"
  unset KAGENT_OWNER_PASSWORD KAGENT_READWRITE_PASSWORD SUBSTRATE_OWNER_PASSWORD SUBSTRATE_READWRITE_PASSWORD
fi
