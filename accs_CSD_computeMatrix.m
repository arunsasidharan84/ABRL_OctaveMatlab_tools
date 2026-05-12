function [G,H] = accs_CSD_computeMatrix(chanlist,varargin)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% accs_CSD_computeMatrix
%   - To compute the matrices required for current source density or
%     laplacian transform calculation using Perrin et al method
% 
% Usage:    [G,H] = accs_CSD_computeMatrix(chanlist)
% 
% Inputs:
%   chanlist = string array of channel list
% 
% Optional Inputs:
%   leg_order : order of Legendre polynomial  [Default is 20]
% 
% Outputs:
%   G = G electrodes-by-electrodes matrix (SP spline)
%   H = H electrodes-by-electrodes matrix (CSD spline) 
% 
% Disclaimer:
%    This code is originally from mikexcohen@gmail.com, and is based on
%    Perrin, Pernier, Bertrand, and Echallier (1989). PubMed #2464490
% 
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Original author: 2014 Mike X Cohen (mikexcohen@gmail.com)
% Modified author: Oct 2018; Arun Sasidharan, ABRL
% 
% Copyright (C) 2014 Mike X Cohen (mikexcohen@gmail.com)
% Copyright (C) 2018 ABRL, Axxonet System Technologies Pvt Ltd., Bengaluru, India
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

if nargin<1
    help accs_CSD_computeMatrix
    error('Read help file!')
end

% Get channel locations
[chan_loc,chan_absent] = accs_generateChanlocs(chanlist);
chanlist(chan_absent) = [];% Remove channels without channel locations
x = [chan_loc.X];
y = [chan_loc.Y];
z = [chan_loc.Z];
numelectrodes = numel(chanlist);

% initialize
G       = zeros(numelectrodes);
H       = zeros(numelectrodes);
cosdist = zeros(numelectrodes);

% default parameters based on number of electrodes (Ref: fieldTrip's "ft_scalpcurrentdensity")
if numelectrodes >= 128
    m = 3; leg_order = 32;
elseif numelectrodes >= 64
    m = 3; leg_order = 20;
elseif numelectrodes >= 32
    m = 4; leg_order = 14;
else
    m = 4; leg_order = 9;
end

if numel(varargin)>0 && ~isempty(varargin{1})
    leg_order = varargin{1};
end

% scale XYZ coordinates to unit sphere
[~,~,spherical_radii] = cart2sph(x,y,z);
maxrad = max(spherical_radii);
x = x./maxrad;
y = y./maxrad;
z = z./maxrad;

for i=1:numelectrodes
    for j=i+1:numelectrodes
        cosdist(i,j) = 1 - (( (x(i)-x(j))^2 + (y(i)-y(j))^2 + (z(i)-z(j))^2 ) / 2 );
    end
end
cosdist = cosdist+cosdist' + eye(numelectrodes);


% compute Legendre polynomial
legpoly = zeros(leg_order,numelectrodes,numelectrodes);
for ni=1:leg_order
    temp = legendre(ni,cosdist);
    legpoly(ni,:,:) = temp(1,:,:);
end

% precompute electrode-independent variables
twoN1  = 2*(1:leg_order)+1;
gdenom = ((1:leg_order).*((1:leg_order)+1)).^m;
hdenom = ((1:leg_order).*((1:leg_order)+1)).^(m-1);

for i=1:numelectrodes
    for j=i:numelectrodes
        
        g=0; h=0;
        
        for ni=1:leg_order
            % compute G and H terms
            g = g + (twoN1(ni)*legpoly(ni,i,j)) / gdenom(ni);
            h = h - (twoN1(ni)*legpoly(ni,i,j)) / hdenom(ni);
        end
        G(i,j) =  g/(4*pi);
        H(i,j) = -h/(4*pi);
    end
end

% mirror matrix
G=G+G'; H=H+H';

% correct for diagonal-double
G = G-eye(numelectrodes)*G(1)/2;
H = H-eye(numelectrodes)*H(1)/2;

