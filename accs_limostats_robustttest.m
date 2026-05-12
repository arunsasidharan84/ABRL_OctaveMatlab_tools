function [limoresults] = accs_limostats_robustttest(condn1values,condn2values,chanloc,nboot,testtype,neighbourdist)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% accs_limostats_robustttest
%   - To do LIMO statistics: Robust t-test with tfce 
% 
% Usage: [limoresults] = accs_limostats_robustttest(condn1values,condn2values,chanlist)
% 
% Inputs:
%       condn1values = [nchan x nsamples]
%		condn2values = [nchan x nsamples]
%       chanloc      = channel location in EEGLAB format
%		nboot 		 = number of bootstrapping 
%		testtype 	 = 2: two sample t-test | 3: paired t-test
%       neighbourdist = distance of neibouring electrodes [Default = 55]
% 
% Outputs:
%       limoresults  = 
%			effectsize
%			tvalue
%			pvalue
%			tfce_score
%		[LIMO outputs the results to a folder, from which the relevant data 
%		is extracted and then deleted] 
%
% DISCLAIMER: Requires LIMO toolbox inside EEGLAB 
% 
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Original author: Nov 2022; Arun Sasidharan, CCS, NIMHANS
% Copyright (C) 2022 CCS, NIMHANS, Bengaluru, India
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
if ~exist('nboot','var')
	nboot = 200;
end
if ~exist('testtype','var')
	testtype = 2;
end
if ~exist('neighbourdist','var')
	neighbourdist = 55;
end


%% Make sure the number of values for both conditions are same
nvalues = min(size(condn1values,2),size(condn2values,2));
condn1values = condn1values(:,1:nvalues);
condn2values = condn2values(:,1:nvalues);

%% Make sure LIMO toolbox path is addded
[limopath,~] = fileparts(which('eegplugin_limo'));
if isempty(limopath)
	eeglab nogui
    [limopath,~] = fileparts(which('eegplugin_limo'));
end
addpath([limopath,'/limo_cluster_functions']);

%% Create a temp folder to save LIMO outputs
outputDir = [userpath,'/limo_results_',char(datetime("now",'Format','yMMd_HHmmss'))];
mkdir(outputDir)

%% Create channeighbstructmat 
[~,channeighbstructmat] = accs_elecneighbours(chanloc,neighbourdist); 

%% Create a LIMO file
LIMO.dir                        = outputDir;
LIMO.Type                       = 'Power';
LIMO.Analysis                   = 'Frequency';
LIMO.data.data_dir              = repmat({'LIMO.dir'},1,nvalues);
LIMO.data.data                  = repmat({'Betas.mat'},1,nvalues);
LIMO.data.chanlocs              = chanloc;
LIMO.data.start                 = 1;
LIMO.data.end                   = 1;
LIMO.data.trim1                 = 1;
LIMO.data.trim2                 = 1;
LIMO.data.sampling_rate         = 0;
LIMO.data.neighbouring_matrix   = channeighbstructmat;
LIMO.design.nb_conditions       = 2;
LIMO.design.nb_continuous       = 0;
LIMO.design.nb_items            = [nvalues,nvalues];
LIMO.design.tfce                = 1;
LIMO.Bootstrap                  = 1;
LIMO.design.bootstrap           = nboot;
% LIMO.design.bootstrap = 1;

switch testtype
	case 2
        LIMO.design.name = 'Two samples';
    case 3
        LIMO.design.name = 'Paired';
end
save([outputDir,'/LIMO.mat'],'LIMO');

%% Compute Robust t-test
cd(outputDir)
% limo_random_robust(testtype,...
% 	reshape(condn1values,[size(condn1values,1),1,size(condn1values,2)]),...
% 	reshape(condn2values,[size(condn2values,1),1,size(condn2values,2)]),...
% 	1,nboot,1);
limo_random_robust(testtype,...
	reshape(condn1values,[size(condn1values,1),1,size(condn1values,2)]),...
	reshape(condn2values,[size(condn2values,1),1,size(condn2values,2)]),...
	1,LIMO);

%% Get LIMO data
cd(outputDir)
switch testtype
	case 2
		%load('two_samples_ttest_parameter_1_.mat');
		testfilename = dir('*two_samples_ttest*.mat');
		load(testfilename.name);
		ttest_data = two_samples;
	case 3
		%load('paired_samples_ttest_parameter_1.mat');
		testfilename = dir('*paired_samples_ttest*.mat');
		load(testfilename.name);
		ttest_data = paired_samples;
end

cd([outputDir,'/tfce'])
switch testtype
	case 2
		%load('tfce_two_samples_ttest_parameter_1_.mat');
		testfilename = dir('*tfce_two_samples_ttest*.mat');
		load(testfilename.name);
        try
            tfce_data = tfce_score;
        catch
		    tfce_data = tfce_two_samples;
        end
	case 3
		%load('tfce_paired_samples_ttest_parameter_1.mat');
		testfilename = dir('*tfce_paired_samples_ttest*.mat');
		load(testfilename.name);
        try
            tfce_data = tfce_score;
        catch
		    tfce_data = tfce_paired_samples;
        end
end


% Effect-size     
meandiff_data 	= squeeze(ttest_data(:,:,1));
df_data 		= (ttest_data(:,:,3));
SE_data 		= squeeze(ttest_data(:,:,2));
SD_data 		= sqrt(df_data+5) .* SE_data;
limoresults.effectsize 	= meandiff_data ./ SD_data;

% tfce
limoresults.tfce_score 	= tfce_data;
limoresults.tvalue 		= (ttest_data(:,:,4));
limoresults.pvalue 		= (ttest_data(:,:,5));

%% Remove the temporary output folder
try
    cd(outputDir)
    cd ..
    rmdir(outputDir, 's')
%     cd(baseDir)
catch
end