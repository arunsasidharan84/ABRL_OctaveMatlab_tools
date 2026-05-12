function [EEGdata,G,Gi] = accs_sphericalinterpolate(EEGdata,chanlist,bad_electrodes,varargin)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% accs_sphericalinterpolate   
%   - Interpolate EEG electrodes using Perrin et al algorithm.
% 
% Inputs 
%       EEGdata          = EEG data to interpoate [nchan x nsamples] 
%       chanlist         = string array of channel list or chanloc structure
%       bad_electrodes   = index of electrodes to interpolate
%
% Optional Inputs:
%       leg_order   = order of Legendre polynomial (default is 10)
%       smoothing   = G smoothing parameter (lambda), set to 1e-5 by default
%
% Outputs
%       EEGdata     = EEG data with bad channels interpoated [nchan x nsamples]
%       G           = G matrix for good electrodes
%       Gi          = G matrix for interpolated electrodes
% 
% DISCLAIMER:
%   This is an implementation of algorithms described by Perrin, Pernier, 
%   Bertrand, and Echallier (1989). PubMed #2464490 
%   This code is written based on Mike X Cohen's book titled 
%   "Analyzing Neural Time Series Data"(MIT Press)
%   Mike X Cohen (mikexcohen@gmail.com)
% 
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Original author: 2014 Mike X Cohen (mikexcohen@gmail.com)
% Modified author: Jun 2017; Arun Sasidharan, ABRL
% 
% Copyright (C) 2014 Mike X Cohen (mikexcohen@gmail.com)
% Copyright (C) 2017 ABRL, Axxonet System Technologies Pvt Ltd., Bengaluru, India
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

if nargin<3
    help accs_sphericalinterpolate
    error('Read help file!')
end

%% Get channel locations
if iscell(chanlist)
    [channelLocations,~] = accs_generateChanlocs(chanlist);
elseif isstruct(chanlist) && isfield(chanlist,'X') &&...
        isfield(chanlist,'Y') && isfield(chanlist,'Z')
    channelLocations = chanlist;
end
x = [channelLocations.X];
y = [channelLocations.Y];
z = [channelLocations.Z];

%% Separate the good and bad electrodes

good_electrodes = true(size(x));
good_electrodes(bad_electrodes) = false;

gx = x(good_electrodes);
gy = y(good_electrodes);
gz = z(good_electrodes);
bx = x(bad_electrodes);
by = y(bad_electrodes);
bz = z(bad_electrodes);

numelectrodes  = numel(gx);
numelectrodesi = numel(bx);

m = 2;
if numel(varargin)>0 && ~isempty(varargin{1})
    leg_order=varargin{1};
else
    leg_order=30;
end

% Scale XYZ coordinates to unit sphere
[~,~,spherical_radii] = cart2sph(x,y,z);
maxrad = max(spherical_radii);
gx = gx./maxrad;
gy = gy./maxrad;
gz = gz./maxrad;
bx = bx./maxrad;
by = by./maxrad;
bz = bz./maxrad;

%% Compute G matrix for good electrodes

% Initialize
G = zeros(numelectrodes);
cosdist = zeros(numelectrodes);

for i=1:numelectrodes
    for j=i+1:numelectrodes
        cosdist(i,j) = 1 - (( (gx(i)-gx(j))^2 + (gy(i)-gy(j))^2 + (gz(i)-gz(j))^2 ) / 2 );
    end
end
cosdist = cosdist+cosdist' + eye(numelectrodes);


% Compute Legendre polynomial
legpoly = zeros(leg_order,numelectrodes,numelectrodes);
for ni=1:leg_order
    temp = legendre(ni,cosdist);
    legpoly(ni,:,:) = temp(1,:,:);
end

% Precompute electrode-independent variables
twoN1  = 2*(1:leg_order)+1;
gdenom = ((1:leg_order).*((1:leg_order)+1)).^m;

for i=1:numelectrodes
    for j=i:numelectrodes
        
        g=0;
        for ni=1:leg_order
            % Compute G and H terms
            g = g + (twoN1(ni) * legpoly(ni,i,j)) / gdenom(ni);
        end
        G(i,j) =  g/(4*pi);
    end
end
% Symmetric matrix
G = G + G';
G = G - eye(numelectrodes)*G(1)/2;

% Add smoothing constant to G diagonal
if numel(varargin)==2
    smoothing=varargin{2};
else
    smoothing=1e-5;
end

% Add smoothing constant to diagonal 
% (change G so output is unadulterated)
Gs = G + eye(numelectrodes)*smoothing;

%% Compute G matrix for to-be-interpolated electrodes

Gi = zeros(numelectrodesi,numelectrodes);
cosdisti = zeros(numelectrodesi);

for i=1:numelectrodesi
    for j=1:numelectrodes
        cosdisti(i,j) = 1 - (((bx(i)-gx(j))^2 + (by(i)-gy(j))^2 + (bz(i)-gz(j))^2) /2);
    end
end

% Compute Legendre polynomial
legpolyi = zeros(leg_order,numelectrodesi,numelectrodes);
for ni = 1:leg_order
    temp = legendre(ni,cosdisti);
    legpolyi(ni,:,:) = temp(1,:,:);
end

for i=1:numelectrodesi
    for j = 1:numelectrodes
        
        g=0;
        for ni=1:leg_order
            % Compute G and H terms
            g = g + (twoN1(ni) * legpolyi(ni,i,j)) / gdenom(ni);
        end
        Gi(i,j) =  g/(4*pi);
    end
end

%% Interpolate

% Reshape data to electrodes X time/trials
orig_data_size = squeeze(size(EEGdata));
if any(orig_data_size==1)
    EEGdata=EEGdata(:);
else
    EEGdata = reshape(EEGdata,orig_data_size(1),prod(orig_data_size(2:end)));
end

% Interpolate and reshape to original data size
EEGdata(bad_electrodes,:) = Gi*(pinv(G)*EEGdata(good_electrodes,:));
EEGdata = reshape(EEGdata,orig_data_size);

%% end