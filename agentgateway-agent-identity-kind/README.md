# Build an agentgateway plugin: agent identity for kagent

Enterprise-only lab for Solo Enterprise for agentgateway and Solo Enterprise for kagent.

The walkthrough is in [index.html](index.html). The source of the plugin is in [tjorourke/agentgateway-agent-identity-plugin](https://github.com/tjorourke/agentgateway-agent-identity-plugin).

Optional script, with the two licence variables exported:

    ./scripts/quick.sh up
    ./scripts/quick.sh test
    ./scripts/quick.sh teardown

Set AGENTGATEWAY_LICENSE_KEY and KAGENT_LICENSE_KEY, or point SECRETS_FILE at a file that defines them. SOLO_LICENSE_KEY is accepted as a fallback for KAGENT_LICENSE_KEY. Set PLUGIN_DIR to build an existing plugin checkout.

The script creates the kind cluster agentid-lab and stores its kubeconfig in /tmp/agentid-lab-state/kubeconfig. Change CLUSTER to use a different cluster name. Teardown deletes that cluster and reads Docker's container list to confirm it is gone.
