import { run } from "hardhat";

async function main() {
    const contractAddress = "YOUR_CONTRACT_ADDRESS_HERE"; // Populate this after deployment

    console.log("Verifying contract...");
    try {
        await run("verify:verify", {
            address: contractAddress,
            constructorArguments: [], // Proxy has no constructor args, implementation is verified differently usually
        });
    } catch (e: any) {
        if (e.message.toLowerCase().includes("already verified")) {
            console.log("Already verified!");
        } else {
            console.log(e);
        }
    }
}

main().catch((error) => {
    console.error(error);
    process.exitCode = 1;
});
