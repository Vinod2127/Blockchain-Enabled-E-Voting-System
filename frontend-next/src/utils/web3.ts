import { ethers } from 'ethers';

declare global {
  interface Window {
    ethereum?: any;
  }
}

/**
 * Check if MetaMask is installed
 */
export const isMetaMaskInstalled = (): boolean => {
  return typeof window !== 'undefined' && typeof window.ethereum !== 'undefined';
};

/**
 * Get Web3 provider
 */
export const getProvider = (): ethers.providers.Web3Provider | null => {
  if (!isMetaMaskInstalled()) {
    return null;
  }
  return new ethers.providers.Web3Provider(window.ethereum);
};

/**
 * Get signer (connected wallet)
 */
export const getSigner = async (): Promise<ethers.Signer | null> => {
  const provider = getProvider();
  if (!provider) return null;
  
  try {
    await provider.send('eth_requestAccounts', []);
    return provider.getSigner();
  } catch (error) {
    console.error('Error getting signer:', error);
    return null;
  }
};

/**
 * Connect wallet
 */
export const connectWallet = async (): Promise<string | null> => {
  if (!isMetaMaskInstalled()) {
    alert('Please install MetaMask to use this application');
    return null;
  }

  try {
    const provider = getProvider();
    if (!provider) return null;

    const accounts = await provider.send('eth_requestAccounts', []);
    return accounts[0];
  } catch (error: any) {
    console.error('Error connecting wallet:', error);
    if (error.code === 4001) {
      alert('Please connect to MetaMask');
    } else {
      alert('Error connecting to wallet');
    }
    return null;
  }
};

/**
 * Get current account
 */
export const getCurrentAccount = async (): Promise<string | null> => {
  if (!isMetaMaskInstalled()) return null;

  try {
    const provider = getProvider();
    if (!provider) return null;

    const accounts = await provider.listAccounts();
    return accounts[0] || null;
  } catch (error) {
    console.error('Error getting current account:', error);
    return null;
  }
};

/**
 * Format address for display
 */
export const formatAddress = (address: string): string => {
  if (!address) return '';
  return `${address.substring(0, 6)}...${address.substring(address.length - 4)}`;
};

/**
 * Switch to localhost network
 */
export const switchToLocalhost = async (): Promise<boolean> => {
  if (!isMetaMaskInstalled()) return false;

  try {
    await window.ethereum.request({
      method: 'wallet_switchEthereumChain',
      params: [{ chainId: '0x7A69' }], // 31337 in hex
    });
    return true;
  } catch (error: any) {
    // If the chain doesn't exist, add it
    if (error.code === 4902) {
      try {
        await window.ethereum.request({
          method: 'wallet_addEthereumChain',
          params: [
            {
              chainId: '0x7A69',
              chainName: 'Localhost 8545',
              nativeCurrency: {
                name: 'Ethereum',
                symbol: 'ETH',
                decimals: 18,
              },
              rpcUrls: ['http://127.0.0.1:8545'],
            },
          ],
        });
        return true;
      } catch (addError) {
        console.error('Error adding localhost network:', addError);
        return false;
      }
    }
    console.error('Error switching network:', error);
    return false;
  }
};
