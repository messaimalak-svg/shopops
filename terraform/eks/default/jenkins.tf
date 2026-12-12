module "jenkins" {
  source = "../../lib/jenkins"

  vpc_id    = module.vpc.inner.vpc_id
  subnet_id = module.vpc.inner.public_subnets[0]
}