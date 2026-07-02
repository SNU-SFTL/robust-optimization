import numpy
import torch
from torch.utils.data import Dataset
import numpy as np


class FuseDataset(Dataset):
    def __init__(self, inputs, outputs, transform=None):
        self.inputs = inputs
        self.outputs = outputs
        self.transform = transform

    def __len__(self):
        return len(self.inputs[0])

    def __getitem__(self, idx):

        input_tensor_list = []
        for single_input in self.inputs:
            single_input = torch.from_numpy(single_input[idx]).to(dtype=torch.float)
            input_tensor_list.append(single_input)
        single_input = torch.cat(input_tensor_list, dim=0)

        single_output = torch.from_numpy(self.outputs[idx]).to(dtype=torch.float)

        return single_input, single_output


"""
inputs: [(batch_size, 1(channel), nx, ny), (batch_size, 1(channel), nx, ny), ...]
scalars: [(batch_size, 1), (batch_size, 1), ...]
outputs: (batch_size, 1)

"""
class FuseScalarDataset(Dataset):
    def __init__(self, inputs, scalars, outputs, transform=None):
        self.inputs = inputs
        self.scalars = scalars
        self.outputs = outputs
        self.transform = transform

    def __len__(self):
        return len(self.inputs[0])

    def __getitem__(self, idx):

        input_tensor_list = []
        for single_input in self.inputs:
            single_input = torch.from_numpy(single_input[idx]).to(dtype=torch.float)
            input_tensor_list.append(single_input)
        single_input = torch.cat(input_tensor_list, dim=0)

        scalar_list = []
        for single_scalar_list in self.scalars:
            scalar_list.append(single_scalar_list[idx])

        single_scalars = torch.from_numpy(np.array(scalar_list)).to(dtype=torch.float).reshape(len(self.scalars))

        single_output = torch.from_numpy(self.outputs[idx]).to(dtype=torch.float) #if type(self.outputs[idx])==numpy.ndarray else self.outputs[idx]

        return single_input, single_scalars, single_output
