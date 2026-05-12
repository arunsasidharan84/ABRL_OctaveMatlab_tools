function [output_locs,grid_scale] = accs_reduceVoxelResolution(input_locs,n_grid)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% accs_reduceVoxelResolution
%   - To reduce voxel resolution so that the volume grid size become smaller
%     Useful to allow plotting of volume data without memory overload  
% 
% Usage: [output_locs] = accs_reduceVoxelResolution(input_locs,n_grid)
% 
% Inputs:
%       input_locs  = original diplole locations 
%                     (2D array - dipole X 3 axes)
%       n_grid      = number of grids for the downsampling
%                     (integer)  OR
%                     can instead use "grid_scale"
% 
% Outputs:
%       output_locs = new diplole locations with reduced resolution 
%                     (2D array - dipole X 3 axes)
%       grid_scale  = array of location values to which the grids are scaled
% 
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Original authors: Jun 2019; Arun Sasidharan, ABRL
% 
% Copyright (C) 2019 ABRL, Axxonet System Technologies Pvt Ltd., Bengaluru, India
% 
% Permission is hereby granted, free of charge, to any person obtaining a 
% copy of this software and associated documentation files (the "Software"), 
% to deal in the Software without restriction, including without limitation 
% the rights to use, copy, modify, merge, publish, distribute, sublicense, 
% and/or sell copies of the Software, and to permit persons to whom the 
% Software is furnished to do so, subject to the following conditions:
% 
% The above copyright notice and this permission notice shall be included 
% in all copies or substantial portions of the Software.
% 
% THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS 
% OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, 
% FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL 
% THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR 
% OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, 
% ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR 
% OTHER DEALINGS IN THE SOFTWARE.
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
output_locs = ones(size(input_locs))*nan;
locs_scale  = unique(input_locs);

if nargin < 2 || ~exist('n_grid','var') 
    n_grid = 64;
end
if isnumeric(n_grid) && length(n_grid)>2
    grid_scale  = n_grid;
    n_grid      = length(n_grid);
else
    grid_scale  = linspace(locs_scale(1),locs_scale(end),n_grid);
end

grid_delta  = median(diff(grid_scale))/2;

for grid_no = 1:n_grid
    output_locs(abs(input_locs(:,1) - grid_scale(grid_no))<grid_delta,1) = grid_scale(grid_no);
    output_locs(abs(input_locs(:,2) - grid_scale(grid_no))<grid_delta,2) = grid_scale(grid_no);
    output_locs(abs(input_locs(:,3) - grid_scale(grid_no))<grid_delta,3) = grid_scale(grid_no);
end

end