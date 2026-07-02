import numpy as np
import matplotlib.pyplot as plt
from scipy.stats import boxcox

# Generating a sample numpy array
np.random.seed(42)
data = np.random.exponential(scale=2.0, size=1000)

# Plotting the original value distribution
plt.figure(figsize=(6, 6))
plt.hist(data, bins=50, alpha=0.7, color='blue')
plt.title('Original Data Distribution')
plt.xlabel('Value')
plt.ylabel('Frequency')
plt.grid(True)
plt.show()

# Applying Box-Cox transformation
lambda_value = 0.14
data_boxcox = boxcox(data, lmbda=lambda_value)

# Plotting the Box-Cox transformed value distribution
plt.figure(figsize=(12, 6))
plt.hist(data_boxcox, bins=50, alpha=0.7, color='green')
plt.title('Box-Cox Transformed Data Distribution')
plt.xlabel('Value')
plt.ylabel('Frequency')
plt.grid(True)
plt.show()
