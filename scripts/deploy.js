const hre = require("hardhat");
const fs = require("fs");

async function main() {
  const [deployer] = await hre.ethers.getSigners();

  console.log("====================================");
  console.log("Network:", hre.network.name);
  console.log("ChainId:", (await hre.ethers.provider.getNetwork()).chainId.toString());
  console.log("Deployer:", deployer.address);
  console.log("====================================");

  // 1) Deploy AuthorizationManager
  const Auth = await hre.ethers.getContractFactory("AuthorizationManager");
  const auth = await Auth.deploy();
  await auth.waitForDeployment();

  const authAddress = await auth.getAddress();
  console.log("AuthorizationManager deployed:", authAddress);

  // Initialize with deployer as signer
  const tx1 = await auth.initialize(deployer.address);
  await tx1.wait();
  console.log("AuthorizationManager initialized with signer:", deployer.address);

  // 2) Deploy SecureVault
  const Vault = await hre.ethers.getContractFactory("SecureVault");
  const vault = await Vault.deploy();
  await vault.waitForDeployment();

  const vaultAddress = await vault.getAddress();
  console.log("SecureVault deployed:", vaultAddress);

  // Initialize vault with auth manager address
  const tx2 = await vault.initialize(authAddress);
  await tx2.wait();
  console.log("SecureVault initialized with auth manager:", authAddress);

  // Save addresses for evaluator
  const out = {
    network: hre.network.name,
    chainId: (await hre.ethers.provider.getNetwork()).chainId.toString(),
    deployer: deployer.address,
    authorizationManager: authAddress,
    vault: vaultAddress,
  };

  if (!fs.existsSync("./deployments")) fs.mkdirSync("./deployments");
  fs.writeFileSync("./deployments/addresses.json", JSON.stringify(out, null, 2));

  console.log("Saved deployments/addresses.json ✅");
  console.log("====================================");
}

main().catch((err) => {
  console.error(err);
  process.exitCode = 1;
});
