import numpy as numpy 

def int8_to_hex(val):
    unsigned_val = val & 0xFF; #convert signed int8 to unsigned int [0,255]
    return f"{unsigned_val:02x}"

def main():
    adress = r"C:\YONGA\OpenHardware\HW1\WeightRom\weights_qat_int8.npz"
    #load the compressed numpy archive
    npz_path = adress

    try:
        data = numpy.load(npz_path)
    except: 
        print(f"Error: Could not find file {npz_path}")
        return
    
    #Defining the exact layer sequence to match the neural network topology
    #This ensures memory adresses match control FSM expectations
    layer_order = [
'conv1r.weight',
    'conv1i.weight',
    'conv1g.weight',
    'conv1g.bias',
    'conv2r.weight',
    'conv2i.weight',
    'conv2g.weight',
    'conv2g.bias',
    'conv3r.weight',
    'conv3i.weight',
    'conv3g.weight',
    'conv3g.bias',
    'conv4r.weight',
    'conv4i.weight'
    ]

    all_hex_weights = []

    #processing each layer
    for layer in layer_order:
        if layer in data:
            #flatten the multi-D weight matrix into 1-D sequence
            
            flattened_weights = data[layer].flatten()
            
            #Convert each INT8 weight to hex string and append to main list

            for weight in flattened_weights:
                hex_str = int8_to_hex(int(weight))
                all_hex_weights.append(hex_str)

            print(f"Processed layer: {layer} ({len(flattened_weights)} weights added)")
        else:
            print(f"Warning: Layer '{layer}' not found in the .npz archive.")

    total_extracted = len(all_hex_weights)
    print(f"Total weights extracted: {total_extracted}")
    #safety constraint validation
    expected_total = 112000
    if total_extracted != expected_total:
        print(f"Warning: Extracted {total_extracted} weights, but expected {expected_total}!")
    
    #Write out the flat .hex file. Each line contains 1 byte/8 bit
    outputh_path = "weights.hex"
    with open(outputh_path, "w") as f:
        for hex_val in all_hex_weights:
            f.write(f"{hex_val}\n")

    print(f"Successfully generated hardware-compatible file: {outputh_path}")

if __name__ == "__main__":
    main();