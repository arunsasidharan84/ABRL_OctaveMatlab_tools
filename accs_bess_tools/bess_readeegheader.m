function headerinfo = bess_readeegheader(filename)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% bess_readeegheader
%   - To read header info from .eeg files of BESS
% 
% Inputs:
%   filename    =   [string] name of the .eeg file to be read
% 
% Outputs:
%   headerinfo  =   [struct] with fields like:
%                   study, subject, dateofbirth, gender, session, recdate,
%                   rectime, recmontage, chanlist
% 
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Original author: Mar 2023; Arun Sasidharan, CCS, NIMHANS & ABRL
% 
% Copyright (C) 2023 ABRL, Axxonet System Technologies Pvt Ltd., Bengaluru, India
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

%% Open the file
fid = fopen(filename,'r');

%% Read the header as a character array
data = fread(fid,512*8,'*char');

%% Close the file
fclose(fid);

%% Crop the header
% headerindx = find(double(data) == 12);
% headerindx(headerindx < 2000) = [];
% data = data(headerindx(1):headerindx(2));

%% Get indices with null character for splitting
indx = [];
for i = [1:8,11,14:31,128:159]%[1:9,11,13:31,128:159,352,33,34,38,44] %[1:31,128:9000]%
    indx = [indx,strfind(data',char(i))]; %#ok<AGROW> 
end
indx = sort(indx);

%% Split into header strings
headerstrings = cell(length(indx),1);
headerstrings{1} = convertCharsToStrings(data(1:indx(1))');
for header_no = 2:length(indx)
    headerstrings{header_no} = convertCharsToStrings(data(indx(header_no-1):indx(header_no))');
end

%% Remove unnecesaary characters
for header_no = 1:length(indx)
    for i = [9,10,12,13,352,33,34,38,44]
        headerstrings{header_no} = strrep(headerstrings{header_no},[char(i),char(0),char(0),char(0)],'');
    end
end

%% Get header section indices
headerinfoindx  = find(cellfun(@(x) numel(x{:}),headerstrings)>6);
sectionindx     = find(cellfun(@(x) numel(x{:}),headerstrings)==5);
sectionindx(diff(sectionindx) == 1) = [];% Remove indices occuring consequtively
sectionindx(sectionindx < headerinfoindx(2)) = [];
bessinfoindx    = find(cellfun(@(x) contains(x,'__'),headerstrings));
% subjinfoindx    = find(cellfun(@(x) contains(x,char(12)),headerstrings));
% sessinfoindx    = find(cellfun(@(x) contains(x,char(9)),headerstrings));


%% Get channel list
chaninfoindx    = find(cellfun(@(x) contains(x,'_Display'),headerstrings));
tempindx    = strfind(headerstrings{chaninfoindx(1)}{:},'_Display');
recmontage  = headerstrings{chaninfoindx(1)}{:}(5:tempindx(1)-1);
chanlist    = split(headerstrings{chaninfoindx(1)}{:}(tempindx(1)+13:tempindx(2)-1),';');
chanlist    = cellfun(@(x) x(1:strfind(x,'(')-1),chanlist,'UniformOutput',false);


%% Extract info
headerinfo = struct();
headerinfo.study        = headerstrings{bessinfoindx(1)}{:}(5:end-6);
headerinfo.subject      = headerstrings{bessinfoindx(2)}{:}(5:end-2);
headerinfo.dateofbirth  = headerstrings{bessinfoindx(2)+5}{:}(5:end-2);
headerinfo.gender       = headerstrings{bessinfoindx(2)+7}{:}(5:5);
headerinfo.session      = headerstrings{bessinfoindx(3)}{:}(5:end-2);
headerinfo.recdate      = headerstrings{bessinfoindx(3)+2}{:}(5:end-2);
headerinfo.rectime      = headerstrings{bessinfoindx(3)+3}{:}(6:end-2);
headerinfo.recmontage   = recmontage;
headerinfo.chanlist     = chanlist;