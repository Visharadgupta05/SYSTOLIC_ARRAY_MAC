import torch

# Read output from Vivado
with open("C:/Users/visha/OneDrive/Documents/output_matrix.txt", "r") as f:

    activation_enable = int(f.readline())

    matrix = []

    for line in f:
        matrix.append(list(map(float, line.split())))

# Convert into PyTorch tensor
C = torch.tensor(matrix)

print("Original Matrix:")
print(C)

# Apply activation functions
if activation_enable == 1:

    print("\nReLU:")
    print(torch.relu(C))

    print("\nSigmoid:")
    print(torch.sigmoid(C))

    print("\nTanh:")
    print(torch.tanh(C))

    print("\nSoftmax:")
    print(torch.softmax(C, dim=1))

else:
    print("\nActivation Disabled")
    print(C)
