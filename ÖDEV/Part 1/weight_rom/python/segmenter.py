import numpy as np

# Set your file path
npz_path = r"C:\YONGA\OpenHardware\HW1\WeightRom\weights_int8.npz"

try:
    data = np.load(npz_path)
    
    print("====================================================")
    print("         NEURAL NETWORK LAYER MEMORY MAP            ")
    print("====================================================")
    
    current_address = 0
    
    # data.files provides a list of all layer keys inside the archive
    for layer in data.files:
        weights = data[layer]
        # Calculate total number of parameters in this specific layer
        num_parameters = weights.size
        
        print(f"Layer Name:      {layer}")
        print(f"Shape:           {weights.shape}")
        print(f"Total Weights:   {num_parameters}")
        print(f"Starting Address: {current_address}")
        print("----------------------------------------------------")
        
        # The next layer starts right after the current layer ends
        current_address += num_parameters
        
    print(f"Final Cumulative Parameter Count: {current_address}")
    print("====================================================")

except FileNotFoundError:
    print(f"Error: Could not find file at {npz_path}")