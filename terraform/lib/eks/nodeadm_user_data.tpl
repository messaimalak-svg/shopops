MIME-Version: 1.0
Content-Type: multipart/mixed; boundary="==ShopOpsNodeConfig=="

--==ShopOpsNodeConfig==
Content-Type: application/node.eks.aws

apiVersion: node.eks.aws/v1alpha1
kind: NodeConfig
spec:
  featureGates:
    InstanceIdNodeName: true
--==ShopOpsNodeConfig==--
