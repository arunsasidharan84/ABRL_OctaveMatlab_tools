function [locs_3D,grid_scale,grid_indx] = accs_convert2Dto3DvoxelLocs(locs_2D,grid_scale,data)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% accs_convert2Dto3DvoxelLocs
%   - To convert 2D voxel locations to 3D boolian matrix
%     Useful 3D source plotting  
% 
% Usage: [locs_3D,locs_scale] = accs_convert2Dto3DvoxelLocs(locs_2D)
% 
% Inputs:
%       locs_2D     = original diplole locations 
%                     (2D array - dipole X 3 axes)      
%       grid_scale  = array of grid location values to scale the 3D matrix
% 
% Optional Input:
%       data        = vector array with data to be assigned to the 3D matrix 
% 
% Outputs:
%       locs_3D     = new 3D dipole with boolian indices or data values 
%                     (3D array; dipole locations as ones and rest as nan)
%       grid_scale  = array of location values to scale the 3D matrix
%       grid_indx   = indices of original diplole locations
%                     (2D array - dipole indices X 3 axes)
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

if nargin < 2 || ~exist('grid_scale','var')
    grid_scale = unique(locs_2D); 
end

if nargin < 3 || ~exist('data','var')
    data = ones(size(locs_2D,1),1); 
end

grid_delta  = median(diff(grid_scale))/2;

% Get voxel indices for the reduced grid   
grid_indx   = zeros(size(locs_2D));
% for source_no = 1:length(locs_2D)
%     grid_indx(source_no,:) = [...
%         find(grid_scale == locs_2D(source_no,1)),...
%         find(grid_scale == locs_2D(source_no,2)),...
%         find(grid_scale == locs_2D(source_no,3)),...
%         ];
% end

for source_no = 1:length(locs_2D)
    try
        grid_indx(source_no,:) = [...
            find(abs(locs_2D(source_no,1) - grid_scale)<=grid_delta,1,'first'),...
            find(abs(locs_2D(source_no,2) - grid_scale)<=grid_delta,1,'first'),...
            find(abs(locs_2D(source_no,3) - grid_scale)<=grid_delta,1,'first'),...
            ];
    catch
        grid_indx(source_no,:) = [...
            find(abs(locs_2D(source_no,1) - grid_scale)<=(grid_delta + 0.01*grid_delta),1,'first'),...
            find(abs(locs_2D(source_no,2) - grid_scale)<=(grid_delta + 0.01*grid_delta),1,'first'),...
            find(abs(locs_2D(source_no,3) - grid_scale)<=(grid_delta + 0.01*grid_delta),1,'first'),...
            ];
    end
end

% Convert from 2D to 3D grid
n_grid   = length(grid_scale); 
locs_3D = ones(n_grid,n_grid,n_grid)*nan;
for voxel_no = 1:length(locs_2D)
    grid_x = grid_indx(voxel_no,1);
    grid_y = grid_indx(voxel_no,2);
    grid_z = grid_indx(voxel_no,3);
    locs_3D(grid_x,grid_y,grid_z) = data(voxel_no); 
end

end