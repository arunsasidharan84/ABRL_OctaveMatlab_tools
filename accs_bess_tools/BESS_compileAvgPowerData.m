%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% BESS_compileAvgPowerData
%   - To compile avg power (Absolute or Relative) exported by BESS to be
%     opened in excel or a statistical software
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
%  - Added robust SD and number of epochs 
% 
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

try
    inputvar = argv();% Get input parameters from commandline
catch
    inputvar = '';
end
    
if ~isempty(inputvar) && isempty(cell2mat(regexp(inputvar,'force-gui')))
    % Get .avg file(s) for compiling
    file_list = inputvar{1};
    [rootDir,file_list,ext1] = fileparts(file_list);
    file_list = [file_list,ext1];
   
else
    % Ask for .txt file(s) for compiling 
    [file_list, rootDir, ~] = uigetfile({'*.txt'}, ...
          'Select .txt file(s) for compiling', ...
          'MultiSelect', 'on');  

end
if ischar(file_list) == 1
  file_list = {file_list};% Take care of single file selection
end

outputDir = uigetdir(rootDir,'Select output folder');

%% Open a compilation file
cd(outputDir);

psd_avg_short_fid = fopen(['PSD_AVG_compiled_channelsAlongRows_',date,'.txt'],'w');
psd_avg_long_fid = fopen(['PSD_AVG_compiled_channelsAlongColumns_',date,'.txt'],'w');

psd_sd_short_fid = fopen(['PSD_SD_compiled_channelsAlongRows_',date,'.txt'],'w');
psd_sd_long_fid = fopen(['PSD_SD_compiled_channelsAlongColumns_',date,'.txt'],'w');

for file_no = 1:length(file_list)

    %% Extract power spectral data
    chanlist = [];power = [];
    cd(rootDir);
    fileName = file_list{file_no};
    [chanlist,power,freqbands,study] = bess_importPowerAscii(fileName);
    
    avg_power = squeeze(trimmean(power,20,2));
    SD_power = squeeze(1.4826*mad(power,1,2));
    n_epochs = size(power,2);
    
    cd(outputDir);
    
    %% Write to file with channels along rows
    % Header
    if file_no==1
        fprintf(psd_avg_short_fid,'File Name\tStudy Name\tSubj Name\tSession Name\tPower type\tNo of epochs\tChannel Name');
        for freq_no = 1:length(freqbands)
            fprintf(psd_avg_short_fid,'\t%sHz',freqbands{freq_no});
        end
        fprintf(psd_avg_short_fid,'\n');
        
        fprintf(psd_sd_short_fid,'File Name\tStudy Name\tSubj Name\tSession Name\tPower type\tNo of epochs\tChannel Name');
        for freq_no = 1:length(freqbands)
            fprintf(psd_sd_short_fid,'\t%sHz',freqbands{freq_no});
        end
        fprintf(psd_sd_short_fid,'\n');
    end

    % Values
    for chan_no = 1:length(chanlist)
        fprintf(psd_avg_short_fid,'%s\t%s\t%s\t%s\t%i\t%s',...
            fileName,...
            study.studyname(strfind(study.studyname,'__')+2:end),...
            study.subjname(strfind(study.subjname,'__')+2:end),...
            study.sessname(strfind(study.sessname,'__')+2:end),...
            study.powertype,...
            n_epochs,...
            chanlist{chan_no});
        for freq_no = 1:length(freqbands)
            fprintf(psd_avg_short_fid,'\t%f',avg_power(chan_no,freq_no));
        end
        fprintf(psd_avg_short_fid,'\n');
        
        fprintf(psd_sd_short_fid,'%s\t%s\t%s\t%s\t%s\t%s\t%i\t%s',...
            fileName,...
            study.studyname(strfind(study.studyname,'__')+2:end),...
            study.subjname(strfind(study.subjname,'__')+2:end),...
            study.sessname(strfind(study.sessname,'__')+2:end),...
            study.powertype,...
            n_epochs,...
            chanlist{chan_no});
        for freq_no = 1:length(freqbands)
            fprintf(psd_sd_short_fid,'\t%f',SD_power(chan_no,freq_no));
        end
        fprintf(psd_sd_short_fid,'\n');
    end
    
    %% Write to file with channels along columns
    % Header
    if file_no==1
        fprintf(psd_avg_long_fid,'File Name\tStudy Name\tSubj Name\tSession Name\tPower type\tNo of epochs\tFreq Band');
        for chan_no = 1:length(chanlist)
            fprintf(psd_avg_long_fid,'\t%s',chanlist{chan_no});
        end
        fprintf(psd_avg_long_fid,'\n');
        
        fprintf(psd_sd_long_fid,'File Name\tStudy Name\tSubj Name\tSession Name\tPower type\tNo of epochs\tFreq Band');
        for chan_no = 1:length(chanlist)
            fprintf(psd_sd_long_fid,'\t%s',chanlist{chan_no});
        end
        fprintf(psd_sd_long_fid,'\n');
    end

    % Values
    for freq_no = 1:length(freqbands)
        fprintf(psd_avg_long_fid,'%s\t%s\t%s\t%s\t%s\t%i\t%sHz',...
            fileName,...
            study.studyname(strfind(study.studyname,'__')+2:end),...
            study.subjname(strfind(study.subjname,'__')+2:end),...
            study.sessname(strfind(study.sessname,'__')+2:end),...
            study.powertype,...
            n_epochs,...
            freqbands{freq_no});
        for chan_no = 1:length(chanlist)
            fprintf(psd_avg_long_fid,'\t%f',avg_power(chan_no,freq_no));
        end
        fprintf(psd_avg_long_fid,'\n');
        
        fprintf(psd_sd_long_fid,'%s\t%s\t%s\t%s\t%s\t%i\t%sHz',...
            fileName,...
            study.studyname(strfind(study.studyname,'__')+2:end),...
            study.subjname(strfind(study.subjname,'__')+2:end),...
            study.sessname(strfind(study.sessname,'__')+2:end),...
            study.powertype,...
            n_epochs,...
            freqbands{freq_no});
        for chan_no = 1:length(chanlist)
            fprintf(psd_sd_long_fid,'\t%f',SD_power(chan_no,freq_no));
        end
        fprintf(psd_sd_long_fid,'\n');
    end
    
end
fclose(psd_avg_short_fid);
fclose(psd_avg_long_fid);
fclose(psd_sd_short_fid);
fclose(psd_sd_long_fid);