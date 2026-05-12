function [colorbar_id] = accs_roiconnections(chanconnections,sphereModel,roi_info,varargin)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% accs_roiconnections
%       - To generate brainMAP with coloured line connections between RoIs
% 
% Usage: [colorbar_id] = accs_roiconnections(chanconnections,sphereModel,roi_info)
%        [colorbar_id] = accs_roiconnections(chanconnections,sphereModel,roi_info,roi_indx)
% 
% Inputs:
%		chanconnections	= structure with the folowing fields:
%               chanconnections.chanPairs (required) - N x 2 matrix,
%                   N being the number of connected channel pairs. 
%                   For example, ds.chanPairs = [7, 12; 13 20]; 
%                   specifies two connected channel pairs (7, 12) and (13, 20).
%               chanconnections.connectStrength (optional) - N x 1 matrix
%                   specifies connection strengths. 
%                   If unspecified, then the connections will be
%                   rendered in a color at the center of the current colormap.
%               chanconnections.connectStrengthLimits (optional) - 1 x 2 matrix
%                   specifies minimum and maximum values of connection 
%                   strengths to display. 
%                   If it is not specified, then the minimum and maximum 
%                   values from chanconnections.connectStrength are used.    
%       sphereModel  = structure with 
%                       dipole locations
%                       center of head sphere
%                       radii & conductivity the sphere layers
%       roi_info     = structure with ROI info
%
% Optional Inputs:
%       colorlims       = 'maxmin' OR 'absmax'
%       colormaptype    = 'cool' (default)
%       roimarkersize   = size of ROI markers; 250 (default)
%
% Outputs:
%		colorbar_id		= colorbar handle
%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Original author: Apr 2021; Arun Sasidharan
% Copyright (C) 2021 CCS, NIMHANS, Bengaluru, India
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

if nargin <= 3 || isempty(varargin{1})
	roi_indx = {1:length(roi_info)};
else
	roi_indx = varargin{1};
end
if nargin <= 4 || isempty(varargin{2})
	colormaptype = 'cool';
else
	colormaptype = varargin{2};
end
if nargin <= 5 || isempty(varargin{3})
	ROIMARKERSIZE = 250;
else
	ROIMARKERSIZE = varargin{3};
end

x = zeros(1,length(roi_indx));
y = zeros(1,length(roi_indx));
z = zeros(1,length(roi_indx));

hold on;
scatter3(...
    sphereModel.dipoles(:,1),...
    sphereModel.dipoles(:,2),...
    sphereModel.dipoles(:,3),...
    'fill','s','MarkerFacealpha',0.1,'MarkerEdgeAlpha',0.1);
for roi_no = 1:length(roi_indx)
    x(roi_no) = mean(sphereModel.dipoles([roi_info(roi_indx{roi_no}).Vertices],1));
    y(roi_no) = mean(sphereModel.dipoles([roi_info(roi_indx{roi_no}).Vertices],2));
    z(roi_no) = mean(sphereModel.dipoles([roi_info(roi_indx{roi_no}).Vertices],3));
    
    scatter3(x(roi_no),y(roi_no),z(roi_no),ROIMARKERSIZE,'fill','o','MarkerEdgeColor','k');
end

%% Add the connection lines
try
    numChanPairs = size(chanconnections.chanPairs, 1);
    conn_color = colormap(colormaptype);
    if ~isfield(chanconnections, 'connectStrength')
        cmapPos = ceil(size(conn_color, 1)/2)*ones(size(chanconnections.chanPairs, 1), 1);
    else
        if ~isfield(chanconnections, 'connectStrengthLimits')
            chanconnections.connectStrengthLimits = [min(chanconnections.connectStrength), max(chanconnections.connectStrength)];
        end
        min_val = chanconnections.connectStrengthLimits(1);
        max_val = chanconnections.connectStrengthLimits(2);
        chanconnections.connectStrength(chanconnections.connectStrength < min_val) = min_val;
        chanconnections.connectStrength(chanconnections.connectStrength > max_val) = max_val;
        if min_val == max_val
            cmapPos = ceil(size(conn_color, 1)/2)*ones(size(chanconnections.chanPairs, 1), 1);
        else
            cmaplim = max(abs([min_val,max_val]));
            cmapPos = round((chanconnections.connectStrength - 0)/(cmaplim)*(size(conn_color, 1) - 1) + 1);
        end

        %% Set map limits and adjust the color map
%         if strcmp(MAPLIMITS,'absmax') 
%             amax = max(abs([min_val,max_val]));
%             amin = -amax;
%         elseif strcmp(MAPLIMITS,'maxmin') || strcmp(MAPLIMITS,'minmax')
%             amin = min_val;
%             amax = max_val;
%         else
%             error('unknown ''maplimits'' value.');
%         end
        
        % If only one value, then make sure colour map is spread around
%         if amin == amax
%             agap = 0.25*amin;
%             amin = min((amin - agap),-eps);
%             amax = max((amax + agap),eps);
%         end
%         caxis([amin,amax]);
    end

    for pair_no = 1:numChanPairs
        plot3(...
            x(chanconnections.chanPairs(pair_no, :)),...
            y(chanconnections.chanPairs(pair_no, :)),...
            z(chanconnections.chanPairs(pair_no, :)),...
            'LineWidth', 2, 'Color', conn_color(cmapPos(pair_no), :));
    end

    
catch
end
hold off;
view(0,90);axis off;title('TOP');
%%  Add a color bar
colorbar_id = colorbar;
colorbar_pos = get(colorbar_id,'position');
colorbar_pos(1) = colorbar_pos(1) + (colorbar_pos(3)*2.5);
colorbar_pos(3) = colorbar_pos(3)/2;
colorbar_pos(4) = colorbar_pos(4)/1.5;
set(colorbar_id,'position',colorbar_pos);
