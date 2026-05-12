%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% BESS_compileCohData
%   - To compile avg Coherence exported by BESS to be
%     opened in excel or a statistical software
% 
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Original author: Nov 2018; Arun Sasidharan, ABRL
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

try
    inputvar = argv();% Get input parameters from commandline
catch
    inputvar = '';
end
    
if ~isempty(inputvar) && isempty(cell2mat(regexp(inputvar,'force-gui')))
    % Get .txt file(s) for compiling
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
coh_short_fid = fopen(['BandCoherence_compiled_channelsAlongRows_',date,'.txt'],'w');
coh_long_fid = fopen(['BandCoherence_compiled_channelsAlongColumns_',date,'.txt'],'w');

for file_no = 1:length(file_list)

    %% Extract power spectral data
    chanpairlist = [];cohdata = [];
    cd(rootDir);
    fileName = file_list{file_no};
    [chanpairlist,cohdata,freqbands] = bess_importCohAscii(fileName);
    
    cd(outputDir);
    
    %% Write to file with channels along rows
    % Header
    if file_no==1
        fprintf(coh_short_fid,'File Name\tChannel Name');
        for freq_no = 1:length(freqbands)
            fprintf(coh_short_fid,'\t%sHz',freqbands{freq_no});
        end
        fprintf(coh_short_fid,'\n');
    end

    % Values
    for chan_no = 1:length(chanpairlist)
        fprintf(coh_short_fid,'%s\t%s',...
            fileName,...
            chanpairlist{chan_no});
        for freq_no = 1:length(freqbands)
            fprintf(coh_short_fid,'\t%f',cohdata(freq_no,chan_no));
        end
        fprintf(coh_short_fid,'\n');
    end
    
    %% Write to file with channels along columns
    % Header
    if file_no==1
        fprintf(coh_long_fid,'File Name\tFreq Band');
        for chan_no = 1:length(chanpairlist)
            fprintf(coh_long_fid,'\t%s',chanpairlist{chan_no});
        end
        fprintf(coh_long_fid,'\n');
    end

    % Values
    for freq_no = 1:length(freqbands)
        fprintf(coh_long_fid,'%s\t%sHz',...
            fileName,...
            freqbands{freq_no});
        for chan_no = 1:length(chanpairlist)
            fprintf(coh_long_fid,'\t%f',cohdata(freq_no,chan_no));
        end
        fprintf(coh_long_fid,'\n');
    end
    
end
fclose(coh_short_fid);
fclose(coh_long_fid);