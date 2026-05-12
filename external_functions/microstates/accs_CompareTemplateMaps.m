function [corr_matrix,mapindx,mapcorr] = accs_CompareTemplateMaps(...
    map1,chanlocs1,map2,chanlocs2,plotmaps,microstatelabels)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% accs_CompareTemplateMaps
%       - To compare microstate maps
% 
% Usage: [corr_matrix,mapindx,mapcorr] = accs_CompareTemplateMaps(map1,chanlocs1,map2,chanlocs2) 
% 
% Inputs:
%		map1        = microstate maps [nTemplates x nChannels] of main prototype
%       chanlocs1   = channel location [EEGLAB format] of main prototype
%       map2        = microstate maps [nTemplates x nChannels] of prototype to compare
%       chanlocs2   = channel location [EEGLAB format] of prototype to compare
% 
% Optional Inputs:
%       plotmaps         = Whether to plot (default: true)
%       microstatelabels = string labels of the main prototype (default: A-F)
% 
% Outputs:
%		corr_matrix      = matrix with spatial correlations between map1 & map2
%       mapindx          = mapping indices of map2 in relation to map1
%       mapcorr          = mapping correlations of map2 in relation to map1
% 
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Original author: Nov 2018; Thomas Koenig
% Modified author: Feb 2025; Arun Sasidharan, CCS
% Copyright (C) 2009-2011 Thomas Koenig
% Copyright (C) 2025 CCS, NIMHANS, Bengaluru, India
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

nChannels1  = size(map1,2);
nChannels2  = size(map2,2);
nTemplates1 = size(map1,1);
nTemplates2 = size(map2,1);

% Check for plot inputs
if nargin<5 || ~exist(plotmaps,'var')
    plotmaps = true;
end
if nargin<6 || ~exist(microstatelabels,'var')
    alphabetlist = string(('A':'Z').').';
    microstatelabels = alphabetlist(1:nTemplates1);
end



% Make sure the maps have same number of channels
if isequal(chanlocs1,chanlocs2)
    Maps1 = map1;
    Maps2 = map2;
else
    if nChannels1 > nChannels2
        
        ResamplingMat = accs_MakeResampleMatrices(chanlocs1,chanlocs2);
        Maps1 = map1 * ResamplingMat';
        Maps2 = map2;
        chanlocs1 = chanlocs2;
    else
        ResamplingMat = accs_MakeResampleMatrices(chanlocs2,chanlocs1);
        Maps1 = map1;
        Maps2 = map2 * ResamplingMat';
        chanlocs2 = chanlocs1;
    end
end

% Compute spatial correlation
corr_matrix = corr(double(Maps1)',double(Maps2)');


% Determine the mappings
mapindx = nan(1,nTemplates1);
mapcorr = nan(1,nTemplates1);
tempC = abs(corr_matrix);
for i = 1:nTemplates1          
    [corrvals,corrindx] = max(tempC(i,:));
    if corrvals > 0.5
        mapindx(i) = corrindx;
        mapcorr(i) = corrvals;
        tempC(i,:) = tempC(i,:)*0;
        tempC(:,corrindx) = tempC(:,corrindx)*0;
    end
end


% Plot
if plotmaps
    clf    

    % Plot head maps
    for i = 1:nTemplates1
        subplot(nTemplates1+1,nTemplates2+1,i * (nTemplates2+1)+1);
        mx = max(abs(Maps1(:)));
        accs_dspCMap(double(Maps1(i,:)),chanlocs1,'Step',mx/8);
        text(-150,0,microstatelabels(i),...
            "FontWeight","bold");
    end
    
    for j = 1:nTemplates2
        subplot(nTemplates1+1,nTemplates2+1,j + 1);
        mx = max(abs(Maps2(:)));
        accs_dspCMap(double(Maps2(j,:)),chanlocs2,'Step',mx/8);
        text(0,150,microstatelabels(mapindx==j),...
            "FontWeight","bold",...
            "HorizontalAlignment",'center');
    end

    
    
    % Plot correlation values
    for i = 1:nTemplates1
        for j = 1:nTemplates2
            if mapindx(i)==j
                fontinfo = {'bold','r'};
            else
                fontinfo = {'normal','k'};
            end
            h = subplot(nTemplates1+1,nTemplates2+1,j + 1 + (nTemplates2+1) * i);
            text(0.5,0.5,sprintf('%3.3f',corr_matrix(i,j)),...
                "FontWeight",fontinfo{1},...
                "Color",fontinfo{2},...
                'HorizontalAlignment','center');
            h.XLim = [0 1];
            h.YLim = [0 1];
            axis(h,'off');
        end
    end
end
