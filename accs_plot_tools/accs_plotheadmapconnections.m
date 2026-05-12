function [colorbar_id] = accs_plotheadmapconnections(chanconnections,chanlist,varargin)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% accs_plotheadmapconnections
%       - To generate headMap with coloured line connections
% 
% Usage: [colorbar_id] = accs_plotheadmapconnections(chanconnections,chanlist)
%        [colorbar_id] = accs_plotheadmapconnections(chanconnections,chanlist,colorlims,colormaptype,connLineWidth)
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
% 
%       chanlist        = cell array with list of channels
%
% Optional Inputs:
%       colorlims       = 'maxmin' OR 'absmax'
%       colormaptype    = 'cool' (default)
%       connLineWidth   = 2  (default)
%       plotcolorbar    = 0 (default) | 1 
%
% Outputs:
%		colorbar_id		= colorbar handle
%
% Dependancy: Uses "kernel_density" function from "econometrics" Octave package
% 
% DISCLAIMER: The code is re-written from "topoplot" function of EEGLAB 
%             and "topoplot_connect" function by praneeth@mit.edu, with
%             modifications and optimizations to allow plotting in Octave.
%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Original author: Aug 1996; Colin Humphries & Scott Makeig, CNL / Salk Institute
% Modified author:         ; Praneeth, praneeth@mit.edu
% Modified author: Aug 2019; Arun Sasidharan, ABRL
% 
% Copyright (C) 1996 Colin Humphries & Scott Makeig, CNL / Salk Institute, USA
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
% Modified on 06-08-2019 by Arun Sasidharan;
%  - bug fix for handling single value
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%


if nargin <= 2 || isempty(varargin{1})
	colorlims = 'absmax';
else
	colorlims = varargin{1};
end
if nargin <= 3 || isempty(varargin{2})
	colormaptype = 'cool';
else
	colormaptype = varargin{2};
end
if nargin <= 4 || isempty(varargin{3})
    connLineWidth = 2;
else
    connLineWidth = varargin{3};
end
if nargin <= 5 || isempty(varargin{4})
    plotcolorbar = 0;
else
    plotcolorbar = varargin{4};
end


%% Default parameters
rmax = 0.5;
MAPLIMITS           = colorlims;    % Options are 'absmax OR 'maxmin';
BACKCOLOR           = [.93 .96 1];  % Figure background
GRID_SCALE          = 150;          % grids size to plot map
CIRCGRID            = 201;          % number of angles to use in drawing circles
AXHEADFAC           = 1.3;          % head to axes scaling factor
BLANKINGRINGWIDTH   = .35;          % width of the blanking ring 
HEADRINGWIDTH       = .007;         % width of the cartoon head ring
HLINEWIDTH          = 2;            % default linewidth for head, nose, ears
HEADCOLOR           = [0 0 0];      % default head outline color (black)
headrad             = 0.5;          % default head outline radius
EMARKER             = '.';          % mark electrode locations with small disks
ECOLOR              = [0 0 0];      % default electrode color (black)
EMARKERLINEWIDTH    = 1;            % default edge linewidth for emarkers

%% Get electrode coordinates
if iscellstr(chanlist)
    [chanlocs,~]    = accs_generateChanlocs(chanlist);
elseif isstruct(chanlist)
    chanlocs = chanlist;
end
Theta           = [chanlocs.theta];
Radii           = [chanlocs.radius];
Theta           = pi/180*Theta;   		% convert degrees to radians
[chanX,chanY]   = pol2cart(Theta,Radii);% transform electrode locations from polar to cartesian coordinates
x               = -chanY;               % rotate cordinates
y               = chanX;                % rotate cordinates

%% Squeeze electrode arc_lengths towards the vertex to plot all inside the head cartoon
plotrad = min(1.0,max(Radii)*1.02);    % default: just outside the outermost electrode location
plotrad = max(plotrad,0.5);            % default: plot out to the 0.5 head boundary
if isempty(plotrad),plotrad = 0.5; end
squeezefac = rmax/plotrad;

%% Open a figure and set the axis
hold on
h = gca; % uses current axes
set(h,'Xlim',[-rmax rmax]*AXHEADFAC,'Ylim',[-rmax rmax]*AXHEADFAC);% specify size of head axes in gca

if ~isempty(y)
	
	x    = x'*squeezefac;        
	y    = y'*squeezefac;   

	%% Make sure outermost channel will be plotted just inside rmax
	xmin = min(-rmax,min(x)); xmax = max(rmax,max(x));
	ymin = min(-rmax,min(y)); ymax = max(rmax,max(y));

	%% Spread data into a square grid
	xi = linspace(xmin,xmax,GRID_SCALE);   % x-axis description (row vector)
	yi = linspace(ymin,ymax,GRID_SCALE);   % y-axis description (row vector)

	try %#ok<ALIGN>
        if isOctave==1; pkg load 'image'; end % add octave package for 'fspecial' function
    catch
    end


	%% Create 2-d grid of coordinates and function values, suitable for 3-d plotting
	[Xi,Yi]     = meshgrid(xi,yi);

	%% Add a mask outside the plotting circle
	mask    = (sqrt(Xi.^2 + Yi.^2) <= rmax); % mask outside the plotting circle   
	
    hold on
    
end

%% Plot filled ring to mask jagged grid boundary
hin     = squeezefac*headrad*(1- HEADRINGWIDTH/2);  % inner head ring radius
rwidth  = BLANKINGRINGWIDTH;                        % width of blanking outer ring
rin     =  rmax*(1-rwidth/2);                       % inner ring radius
if hin>rin
	rin = hin;                                      % dont blank inside the head ring
end

circ    = linspace(0,2*pi,CIRCGRID);
rx      = sin(circ); 
ry      = cos(circ); 
ringx   = [[rx(:)' rx(1) ]*(rin+rwidth)  [rx(:)' rx(1)]*rin];
ringy   = [[ry(:)' ry(1) ]*(rin+rwidth)  [ry(:)' ry(1)]*rin];

% Paint the border with background color
patch(ringx,ringy,zeros(size(ringx)),BACKCOLOR,'edgecolor','none','FaceAlpha',0);

hold on

%% Plot head ring
headx = [rx(:)' rx(1)]*hin;
heady = [ry(:)' ry(1)]*hin;
ringh = plot(headx,heady);
set(ringh, 'color',HEADCOLOR,'linewidth', HLINEWIDTH); hold on

%% Plot ears and nose
base  = rmax-.0046;
basex = 0.18*rmax;	% nose width
tip   = 1.15*rmax; 
tiphw = .04*rmax;	% nose tip half width
tipr  = .01*rmax;	% round the nose tip
q     = .04;        % lengthen the ear
EarX  = [.497-.005, .510, .518, .5299, .5419, .54, .547, .532, .510, .489-.005]; % rmax = 0.5
EarY  = [q+.0555, q+.0775, q+.0783, q+.0746, q+.0555, -.0055, -.0932, -.1313, -.1384, -.1199];
sf    = headrad/plotrad;   % squeeze the model ears and nose by this factor
% plot nose
plot3([basex;tiphw;0;-tiphw;-basex]*sf,[base;tip-tipr;tip;tip-tipr;base]*sf,...
     zeros(size([basex;tiphw;0;-tiphw;-basex])),...
     'Color',HEADCOLOR,'LineWidth',HLINEWIDTH);
% plot left ear 
plot3(EarX*sf,EarY*sf,zeros(size(EarX)),'color',HEADCOLOR,'LineWidth',HLINEWIDTH)    
% plot right ear
plot3(-EarX*sf,EarY*sf,zeros(size(EarY)),'color',HEADCOLOR,'LineWidth',HLINEWIDTH)   

%% Make plot square and large
plotax = gca;
axis square                             % make plot square
axis off

pos = get(gca,'position');
set(plotax,'position',pos);

xlm = get(gca,'xlim');
set(plotax,'xlim',xlm);

ylm = get(gca,'ylim');
set(plotax,'ylim',ylm);                 % copy position and axis limits again

axis equal;
set(gca, 'xlim', [-0.530 0.530]); set(plotax, 'xlim', [-0.530 0.530]);
set(gca, 'ylim', [-0.530 0.530]); set(plotax, 'ylim', [-0.530 0.530]);

%% Add electrode markers
if length(y)>=160
    EMARKERSIZE = 3;
elseif length(y)>=128
    EMARKERSIZE = 3;
elseif length(y)>=100
    EMARKERSIZE = 3;
elseif length(y)>=80
    EMARKERSIZE = 4;
elseif length(y)>=64
    EMARKERSIZE = 5;
elseif length(y)>=48
    EMARKERSIZE = 6;
elseif length(y)>=32 
    EMARKERSIZE = 8;
elseif length(y)>=20 
    EMARKERSIZE = 12;
elseif length(y)<20 
    EMARKERSIZE = 16;    
end

if ~isempty(y)
    plot3(-x,y,zeros(size(x)),...
                EMARKER,'Color',ECOLOR,'markersize',...
                EMARKERSIZE,'linewidth',EMARKERLINEWIDTH);

end

%% Add the connection lines
try
    numChanPairs = size(chanconnections.chanPairs, 1);
    try
        conn_color = colormap(gca,colormaptype);
    catch
        if isvector(colormaptype) && length(colormaptype)==3
            conn_color = repmat(colormaptype,[256,1]);
        else
            conn_color = repmat([0.5,0.5,0.5],[256,1]);
        end
    end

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
%         if min_val == max_val
%             %cmapPos = ceil(size(conn_color, 1)/2)*ones(size(chanconnections.chanPairs, 1), 1);
%             amin = min_val;
%             amax = max_val;
%         else
            %cmaplim = max(abs([min_val,max_val]));
            %% Set map limits and adjust the color map
            if strcmp(MAPLIMITS,'absmax') 
                amax = max(abs([min_val,max_val]));
                amin = -amax;
            elseif strcmp(MAPLIMITS,'maxmin') || strcmp(MAPLIMITS,'minmax')
                amin = min_val;
                amax = max_val;
            else
                error('unknown ''maplimits'' value.');
            end            
%         end
        cmaplim = abs(amin-amax);
        cmapPos = round(((chanconnections.connectStrength - amin)/(cmaplim)*(size(conn_color, 1) - 1) + 1));

        % If only one value, then make sure colour map is spread around
        if amin == amax
            agap = 0.25*amin;
            amin = min((amin - agap),-eps);
            amax = max((amax + agap),eps);
        end
        caxis([amin,amax]);
    end
        
    for pair_no = 1:numChanPairs
        if ~isnan(cmapPos(pair_no))
            plot3(-x(chanconnections.chanPairs(pair_no, :)), y(chanconnections.chanPairs(pair_no, :)), [0, 0], 'LineWidth', connLineWidth, 'Color', conn_color(cmapPos(pair_no), :));
%             quiver3(-x(chanconnections.chanPairs(pair_no, :)), y(chanconnections.chanPairs(pair_no, :)),[0;0], ...
%                 [1;1], [1;1],[1;1],...
%                 'LineWidth', connLineWidth, 'Color', conn_color(cmapPos(pair_no), :));
        end
    end

    
catch
end

%%  Add a color bar
if plotcolorbar
    colorbar_id = colorbar;
    colorbar_pos = get(colorbar_id,'position');
    colorbar_pos(1) = colorbar_pos(1) + (colorbar_pos(3)*2.5);
    colorbar_pos(3) = colorbar_pos(3)/2;
    colorbar_pos(4) = colorbar_pos(4)/1.5;
    set(colorbar_id,'position',colorbar_pos);
end

%% Set background color to match head border
try 
    set(gcf, 'color', BACKCOLOR); 
catch 
end

hold off
axis off

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% END %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%