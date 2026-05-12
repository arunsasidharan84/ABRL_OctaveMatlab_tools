function [fig_ID,cursor_ID] = accs_plotEEGwaveform(EEGdata,srate,chanlist,varargin)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% accs_plotEEGwaveform
%   - To plot EEG data as multi-line waveform snapshot
% 
% Usage:    accs_plotEEGwaveform(EEGdata,srate,chanlist,scale,fig_ID,times,cursor,chan2highlight,plotcolor)
%      OR   h = accs_plotEEGwaveform(EEGdata,srate,chanlist)
% 
% Inputs:
%   EEGdata  = [nchan x nsamples] OR [nchan x nsamples x nepochs] 
%   srate    = sampling rate
%   chanlist = string array of channel list
% 
% Optional Input
%   scale    = scalar value that determins the spread of the waveforms
%               [Default = Auto]
%   fig_ID   = figure ID
%   times    = vector with time values to plot
%   cursor   = sample point at which a vertical cursor need to be drawn
%              0 -> no cursor [Default] 
%   chan2highlight  = vector of channel indices to highlight
%   plotcolor = 'b' [Default]
%   plotlinewidth = 1 [Default]
% 
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Original author: Oct 2018; Arun Sasidharan, ABRL
% 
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
% 
% Modified on: 08 Nov 2018; by Arun Sasidharan
%   - Optimised the code and added channel labels as yticks
% Modified on: 19 Dec 2018; by Arun Sasidharan
%   - Added auto scale as default and displays the scaling factor used
% Modified on: 28 Jun 2019; by Arun Sasidharan
%   - Bug fix for optional arguments
% Modified on: 29 Jun 2019; by Arun Sasidharan
%   - Added optional arguments - time and cursor
% Modified on: 10 May 2020; by Arun Sasidharan
%   - Added optional argument - plot color
% Modified on: 04 Sep 2024; by Arun Sasidharan
%   - allow plotting epochs
% 
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%


[nchans,npnts,nepochs] = size(EEGdata);

if nepochs > 1
    EEGdata = EEGdata(:,:);
end

%% Add numbers as channel labels when not specified
if ~exist('chanlist','var')
    chanlist = strsplit(num2str([1:nchans]))';
elseif isempty(chanlist)
    chanlist = strsplit(num2str([1:nchans]))';
end

if length(varargin) >= 1 && ~isempty(varargin{1}) && isnumeric(varargin{1})
    scale = varargin{1};
else
    % Find scaling factor from data range
    [EEGmin, EEGmax] = deal(min(min(EEGdata,[],2)),max(max(EEGdata,[],2)));
    scale = abs(EEGmin-EEGmax);
end

if length(varargin) >= 2 && ~isempty(varargin{2}) && isgraphics(varargin{2}, 'figure')
    fig_ID = varargin{2};
    figure(fig_ID);
end

if length(varargin) >= 3 && ~isempty(varargin{3}) && numel(varargin{3}) >= npnts*nepochs
    times = varargin{3};
else
    times = (1:npnts*nepochs)/srate;
end

if length(varargin) >= 4 && ~isempty(varargin{4}) && isnumeric(varargin{4})
    cursor = varargin{4};
else
    cursor = 0;
end

if length(varargin) >= 5 && ~isempty(varargin{5}) && isnumeric(varargin{5})
    chan2highlight = varargin{5};
else
    chan2highlight = [];
end

if length(varargin) >= 6 && ~isempty(varargin{6})
    plotcolor = varargin{6};
else
    plotcolor = 'b';
end

if length(varargin) >= 7 && ~isempty(varargin{7})
    plotlinewidth = varargin{7};
else
    plotlinewidth = 1;
end


if nchans ~= length(chanlist)
    error('Channel list do not match the EEG data')
end

if size(chanlist,1)<size(chanlist,2)% Make sure channel labels are oriented right
    chanlist = chanlist';
end


chanlabel_pos = zeros(1,nchans+2);
chanlabel_pos(1) = (nchans+1)*scale;
hold on
for chan = 1:nchans
    yfactor = ones(size(EEGdata(chan,:)))*(nchans-chan+1)*scale;
    chanlabel_pos(chan+1) = (nchans-chan+1)*scale;
	if ismember(chan,chan2highlight)
		fig_ID = plot(times(1:npnts*nepochs),EEGdata(chan,:)+yfactor,'Color','r','LineWidth',plotlinewidth+0.0);
	else
		fig_ID = plot(times(1:npnts*nepochs),EEGdata(chan,:)+yfactor,'Color',plotcolor,'LineWidth',plotlinewidth);  
	end		
    axis on
end
set(gca,'ytick',fliplr(chanlabel_pos));
set(gca,'yticklabel',flipud([' ';chanlist;' ']));
xlabel('Time (s)');
xlim([min(times),max(times)]);
ylim([min(chanlabel_pos),max(chanlabel_pos)]);
title(sprintf('SR: %iHz \t Scaling: %f',srate,scale));

if cursor ~= 0
    cursor_time = times(cursor);
    cursor_ID = plot([cursor_time,cursor_time],[min(chanlabel_pos),max(chanlabel_pos)],'-.r');
end

if nepochs > 1
	for j = npnts:npnts:npnts*nepochs
		xline(times(j),'-.k');
	end
	xticks(times(round(npnts/2):npnts:npnts*nepochs));
	xticklabels((1:nepochs*nepochs));
	xlabel('Epochs');
end

hold off