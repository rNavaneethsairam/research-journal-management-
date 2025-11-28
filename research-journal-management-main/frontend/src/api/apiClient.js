import axios from 'axios';

// Detect if running in Kubernetes (using service DNS) or locally
const getBaseURL = () => {
  const envURL = import.meta.env.VITE_API_URL;
  
  // If explicitly set via environment variable, use that
  if (envURL) {
    return envURL;
  }
  
  // Check if running in Kubernetes (via service DNS)
  // If hostname contains "localhost", it's a local environment
  // Otherwise, assume it's Kubernetes and use service DNS
  if (window.location.hostname === 'localhost' || window.location.hostname === '127.0.0.1') {
    return 'http://localhost:9999/api'; // Local development with port-forward
  }
  
  // Kubernetes environment - use internal service DNS
  return 'http://backend:8080/api';
};

const API_BASE_URL = getBaseURL();

const apiClient = axios.create({
  baseURL: API_BASE_URL,
  headers: {
    'Content-Type': 'application/json',
  },
});

// Add token to requests
apiClient.interceptors.request.use((config) => {
  const token = localStorage.getItem('authToken');
  if (token) {
    config.headers.Authorization = `Bearer ${token}`;
  }
  return config;
});

// Handle 401 responses
apiClient.interceptors.response.use(
  (response) => response,
  (error) => {
    if (error.response?.status === 401) {
      localStorage.removeItem('authToken');
      localStorage.removeItem('user');
      window.location.href = '/login';
    }
    return Promise.reject(error);
  }
);

export default apiClient;
