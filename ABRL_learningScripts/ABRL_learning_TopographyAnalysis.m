%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% ABRL_learning_TopographyAnalysis
%   -   Script that demontrates analysis of scalp topography from BESS exported
%   waveform
% 
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Original author: Nov 2019; Arun Sasidharan, ABRL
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

%% Select & Load an ASCII (text file) exported from BESS Waveform viewer
[filename, rootDir, ~] = uigetfile({'*.txt'}, ...
      'Select .txt file exported from BESS Waveform viewer', ...
      'MultiSelect', 'off'); 
cd(rootDir);
[EEGdata,srate,chanlist] = bess_importWaveformAscii(filename);

%% Global Field Potential (gfp)
% [It is the standard deviation of the data at each time point]
gfp = std(EEGdata,0,1);

gfp_scale = max(max(abs(EEGdata)))/max(abs(gfp));
accs_plotEEGwaveform([EEGdata;gfp*gfp_scale],srate,[chanlist;'GFP'],5,[],[],[],length(chanlist)+1);

%% Maps from two time points
map1 = EEGdata(:,randi(size(EEGdata,2),1));
map2 = EEGdata(:,randi(size(EEGdata,2),1));

%% Dissimilarity (diss) 
% [It is the square root of the mean of the squared differences between the 
% potentials measured at all corresponding electrodes between two time
% points. Dissimilarity ranges from 0 to 2. 
% diss = 2 means that the two maps are inverted, 
% diss = 0 means that they are similar.]
diss = sqrt(mean((map1 - map2).^2));

%% Spatial Correlation (spcorr)
% [Spatial Correlation ranges from -1 to +1. 
% spcorr = -1 means that the two maps are inverted, 
% spcorr = +1 means that they are similar.]
spcorr = mean(map1 .* map2)/(sqrt(mean(map1.^2))*sqrt(mean(map2.^2)));
% spcorr = corr(map1,map2);% Alternative

%% Explained Variance (spexpvar)
% [It is the amount of variance over all electrodes of a given map that is
% explained by another map]
spexpvar = (mean(map1 .* map2).^2)/(mean(map1.^2)*mean(map2.^2));

figure;
subplot(211);accs_plotheadmap(map1,chanlist);title('Map 1');
subplot(212);accs_plotheadmap(map2,chanlist);title('Map 2');
text(0.1,0.70,sprintf('Map Dissimilarity = %2.2f',diss),...
    'FontSize',14,'FontWeight','bold','Color','k','HorizontalAlignment','center');
text(0.1,0.80,sprintf('Spatial Correlation = %2.2f',spcorr),...
    'FontSize',14,'FontWeight','bold','Color','k','HorizontalAlignment','center');
text(0.1,0.90,sprintf('Spatial Explained Variance = %2.2f%%',spexpvar*100),...
    'FontSize',14,'FontWeight','bold','Color','k','HorizontalAlignment','center');


