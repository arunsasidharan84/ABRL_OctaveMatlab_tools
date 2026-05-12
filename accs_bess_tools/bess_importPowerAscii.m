function [chanlist,power,freqbands,study] = bess_importPowerAscii(filename)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% bess_importPowerAscii
%   - To import band power values exported by BESS
% 
% Usage: [chanlist,power,freqbands,study] = axx_BESSimportPower(filename)
% 
% Outputs:
%   chanlist  = string array of channel list
%   power     = [nchans x nepochs x nfreqs]
%   freqbands = cell list of frequency bands
%   study     = structure with STUDY & Session details from BESS (if present)
% 
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Original author: Apr 2017; Arun Sasidharan, ABRL
% 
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
% 
% Modified by Dr Arun Sasidharan;
%   - removing bipolar channels from channel name
% Modified on 09 Oct 2018 by Dr Arun Sasidharan;
%   - getting more details from header
% Modified on 01 Nov 2018 by Dr Arun Sasidharan;
%   - also handle the header difference in files generated from batch mode
% 
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
noofevents = 20000;
paren = @(x, varargin) x(varargin{:}); % Function to do subreferencing

headerline = 0;
study = struct();
%% Get Details from file name
try
    fileID = fopen(filename,'r');
    [filename_header,~] = textscan(fileID, 'FileName: %s[^\n]', 1, 'ReturnOnError', true,'HeaderLines',headerline+1,'Whitespace','\t');
    fclose(fileID);
    filename_header = filename_header{:}{:};
    filename_header(1:strfind(filename_header,'BESS\/Study/')+11) = [];% Remove the path till study folder
    filesep = strfind(filename_header,'/');
    if ~isempty(filesep)
        study.studyname = filename_header(1:filesep(1)-1);
        study.subjname = filename_header(filesep(1)+1:filesep(2)-1);
        study.sessname = filename_header(filesep(2)+1:filesep(3)-1);
        study.filename = filename_header(filesep(3)+1:end);
    else
        study.studyname = [];
        study.subjname = [];
        study.sessname = [];
        study.filename = [];
    end
    
    headerline = headerline+1;
catch
    study.studyname = [];
    study.subjname = [];
    study.sessname = [];
    study.filename = filename(1:strfind(filename,'.eeg')-1);
end
    
%% Get Details of analysis
try
    fileID = fopen(filename,'r');
    [parameter_header,~] = textscan(fileID, '%s[^\n]', 1,'ReturnOnError', true,'HeaderLines',headerline+1,...
        'Delimiter','\t','Whitespace','');
    fclose(fileID);
    parameter_header = parameter_header{:}{:};
    parameter_header = strrep(parameter_header,'#','');
    parameter_header = strsplit(parameter_header,' ');
    study.powertype  = parameter_header{1};
    study.sweeps     = abs(str2double(parameter_header{7}));

    headerline = headerline+1;
catch
    headerline = headerline-1;
    studydetails = strrep(filename,study.filename,'');
    studydetails = regexp(studydetails,'_','split');
    studydetails(cellfun(@(x) isempty(x),studydetails)) = [];
    study.powertype  = studydetails{2};
    study.condition  = studydetails{3};
    study.sweeps     = [];
end

%% Get Details of Frequency bands
fileID = fopen(filename,'r');
[headerdata,~] = textscan(fileID, '%s\t%[^\n]', 1, 'ReturnOnError', true,'HeaderLines',headerline+1);
fclose(fileID);

freqbands = strsplit([headerdata{2}{:}],'\t');
if length(freqbands)==1
    freqbands = regexp([headerdata{2}{:}],'\t\t','split');
end
freqbands = freqbands(2:end);
no_freqbands = length(freqbands);

headerline = headerline+1;

% Remove the last character that may cause error
if isnan(str2double(freqbands{end}(end)))
  freqbands{end}(end) = [];
end

%% Create formatSpec based on number of frequency bands 
% formatSpec = '%d\t%s\r%s\r'; 
formatSpec = '%d\t%s';
for freqno = 1:no_freqbands
  formatSpec = [formatSpec,'\t%s'];% power values
end
formatSpec = [formatSpec,''];
str = fileread(filename);


%% Get the power data
fileID = fopen(filename,'r');
[powerdata,~] = textscan(fileID, formatSpec, noofevents,...
        'ReturnOnError', true,'HeaderLines',headerline+1,'MultipleDelimsAsOne',1,...
        'Whitespace','','Delimiter','\t');
fclose(fileID);

Epochno = unique(powerdata{1});
chanlist = unique(powerdata{2});
chanlist = cellfun(@(x) x(1:paren(strfind(x,'-'),1)-2),...
    chanlist,'UniformOutput',false);
power = str2double([powerdata{3:end}]);

nchans = length(chanlist);
nepochs = length(Epochno);
nfreqs = size(power,2);
while numel(power) < (nchans*nepochs*nfreqs);nepochs = nepochs-1;end
power = power(1:(nchans*nepochs*nfreqs));% remove incomplete epochs before reshaping

power = reshape(power,[nchans,nepochs,nfreqs]);

