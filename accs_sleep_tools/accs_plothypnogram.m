function accs_plothypnogram(stagelist,varargin)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% accs_sleep_StageListCreator
%
% Centre for Consciousness Studies, Neurophysiology, NIMHANS
% 
% Purpose: Plots sleep stage list into hypnogram
% 
% Usage: accs_plothypnogram(stagelist)
%        accs_plothypnogram(stagelist,epochlen,plottime,plotype,plotcolor,plotinfo)
% 
% Inputs:
%       stagelist   = cell array with list of coded sleep stages
% 
% Optional Inputs:
%       epochlen    = scoring epoch in seconds (default = 30) 
%       plottime    = [starttime, intervals, endtime] in hours (default is every 1 hour to fit the data) 
%       plotype     = 'line' (default) OR 'bar'
%       plotcolor   = 'k' or [1,1,1] (default; black for all stages)
%                     'colour' (uses the colours specified in plotinfo for each stage)  
%       cursor      = sample point at which a vertical cursor need to be drawn
%                       0 -> no cursor [Default] 
%       elongate    = 'y' elongate the figure
%                     'n' do not elongate (default)
%       plotinfo    = cell array with {stage code, position, label, colour}
%                     eg:  {...
%                           'W',9,'Wake',[0.5,0,0];...
%                           'R',8,'REM',[1,0,0];...
%                           '1',7,'N1',[0,0,1];...
%                           '2',6,'N2',[0,0,0.75];...
%                           '3',5,'N3',[0,0,0.5];...
%                           };
% 
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Original author: 09 Sep 2014; by Dr Arun Sasidharan, Nphy, NIMHANS
% 
% Copyright (C) 2014 NPHY, NIMHANS, Bengaluru, India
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
% Modified on: 04 Feb 2015; by Dr Arun Sasidharan; 
%   - Added option to get sleep stage data directly from .edf scoring files
% Modified on: 08 Dec 2016; by Dr Arun Sasidharan; 
%   - Reduced figure title
% Modified on: 23 Jun 2018; by Dr Arun Sasidharan; 
%   - Provision to add sleepData structure directly
% Modified on: 05 Oct 2018; by Dr Arun Sasidharan; 
%   - Added correction for the label change in POLYMAN's v2.0
% Modified on: 16 Nov 2019; by Dr Arun Sasidharan; 
%   - Rewrote into a function; added line and bar graph types with colours
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

%% Get the Inputs

nepochs = length(stagelist);

if nargin >= 2 && ~isempty(varargin{1})
    epochlen = varargin{1};
else
    epochlen = 30;
end
    
if nargin >= 3 && ~isempty(varargin{2})
    plottime = varargin{2};
else
    plottime = [0, 1, ceil((nepochs*epochlen)/3600)];
end

if nargin >= 4 && ~isempty(varargin{3})
    plottype = varargin{3};
else
    plottype = 'line';
end

if nargin >= 5 && ~isempty(varargin{4})
    plotcolor = varargin{4};
else
    plotcolor = 'k';
end
if nargin >= 6 && ~isempty(varargin{5}) && isnumeric(varargin{5})
    cursor = varargin{5};
else
    cursor = 0;
end
if nargin >= 7 && ~isempty(varargin{6})
    elongate = varargin{6};
else
    elongate = 'n';
end
if nargin == 8 && ~isempty(varargin{7})
    plotinfo = varargin{7}; 
else
    plotinfo   = {...
                  'W',9,'Wake',[0.543,0,0];...     % Dark Red
                  'R',8,'REM',[1,0.543,0];...      % Dark Orange
                  '1',7,'N1',[0.52,0.80,0.92];...  % SkyBlue
                  '2',6,'N2',[0.25,0.41,0.88];...  % RoyalBlue
                  '3',5,'N3',[0,0,0.543];...       % Dark Blue
                  };
end

times = (1:nepochs)*epochlen/3600;

% Replace each sleep stage names with code numbers
stagelist = cellfun(@(x) {x(end)},stagelist);% make it single character
stagevector = zeros(nepochs,1);
stagematrix = nan(nepochs,size(plotinfo,1));
for stage_no = 1:size(plotinfo,1)
    stagevector(strcmp(stagelist,plotinfo{stage_no,1})) = plotinfo{stage_no,2};
    stagematrix(strcmp(stagelist,plotinfo{stage_no,1}),stage_no) = plotinfo{stage_no,2};
end

% Plot using stair plot
if strcmpi(plottype,'line')
    stairs((1:nepochs)*epochlen/3600,...
        stagevector,'LineStyle','-','Color',[0.75,0.75,0.75],'LineWidth',0.5);
end
hold on
for stage_no = 1:size(plotinfo,1)
    if strcmpi(plotcolor,'Colour')
        stagecolor = plotinfo{stage_no,4};
    else
        stagecolor = plotcolor;
    end
    switch plottype
        case 'line'
            plot((1:nepochs)*epochlen/3600,...
               stagematrix(:,stage_no),'Color',stagecolor,'LineWidth',6);
        case 'bar'
            bar((1:nepochs)*epochlen/3600,stagematrix(:,stage_no),...
                'EdgeColor',stagecolor,'FaceColor',stagecolor);
    end
end
ylim([min([plotinfo{:,2}])-1, max([plotinfo{:,2}])+1]);
xlim([plottime(1), plottime(3)]);
xticks([plottime(1):plottime(2):plottime(3)]);
xlabel('Time (in hours)')
set(gca,'YTickLabel',fliplr(plotinfo(:,3)'), 'YTick',fliplr([plotinfo{:,2}]));
title('HYPNOGRAM', 'FontSize', 12);

if cursor ~= 0
    cursor_time = times(cursor);
    plot([cursor_time,cursor_time],[min([plotinfo{:,2}])-1, max([plotinfo{:,2}])+1],'-.r');
end
hold off
% Elongate the figure
if strcmpi(elongate,'y')
    set(gcf, 'Units', 'Normalized', 'OuterPosition', [0 0.3 1 0.35]);
    set(gcf,'PaperUnits','centimeters','PaperPosition',[0 0 25 10]);
end

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
end