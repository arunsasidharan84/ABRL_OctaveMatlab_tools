function [EEGdata,srate,chanlist,times] = bess_importWaveformAscii(filename)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% bess_importWaveformAscii
%   - To import EEG data exported as ASCII from BESS's Waveform Plot
% 
% Usage: [EEGdata,srate,chanlist] = bess_importWaveformAscii(filename)
% 
% Inputs:
%   filename = [string] name of the ascii file
% 
% Outputs:
%   EEGdata  = [nchan x nsamples]
%   srate    = sampling rate
%   chanlist = string array of channel list
%   times    = time points
% 
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Original author: Aug 2018; Arun Sasidharan, ABRL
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
% Modified on: 04 Oct 2018; by Arun Sasidharan; 
%   Now extracts channel list
% Modified on: 24 Dec 2018; by Arun Sasidharan; 
%   optimised speed
% Modified on: 19 Sep 2019; by Arun Sasidharan; 
%   added timepoints as output
% Modified on: 04 Dec 2019; by Arun Sasidharan; 
%   modified timepoints import to allow negative value and ':' speratation
% 
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

%% Read the text file
fileID = fopen(filename,'r');
[filename_header,~] = textscan(fileID, '%[^\n\r]', 100000, 'ReturnOnError', true);
fclose(fileID);
filename_header = filename_header{:};   

% Get the header info
headerendindx   = find(cellfun(@(x) ~isempty(x),strfind(filename_header,'SamplingRate')));
headerinfo  = regexp([filename_header{headerendindx}],'[=,]','split');
srate   = str2double(headerinfo{2});
npts    = str2double(headerinfo{4});
nchan   = headerendindx - 2;

% Get channel list
chanlist = filename_header(2:headerendindx-1);

% Get time point list
timestamp_indx  = strfind(chanlist{1},'(')+1:strfind(chanlist{1},')')-1;
timestamp_sep   = strfind(chanlist{1}(timestamp_indx),':');
if isempty(timestamp_sep)
    timestamp_sep   = strfind(chanlist{1}(timestamp_indx),'-');
    if length(timestamp_sep) > 1
        timestamp_sep = timestamp_sep(2);
    end
end
timestamp = [...
    str2double(chanlist{1}(timestamp_indx(1:timestamp_sep-1))),...
    str2double(chanlist{1}(timestamp_indx(timestamp_sep+1:end)))...
    ];
times = ((1/srate)*(1:npts))+timestamp(1);
%times = times(1:npts);

% Remove timeinfo from channel names
chanlist = cellfun(@(x) x(1:strfind(x,'(')-1), chanlist,'UniformOutput',false);

%% Extract data from tabular format
if isOctave
	table_data  = filename_header(headerendindx+1:end);
	parameter   = regexp(table_data,'\t','split');
	parameter   = parameter(1:npts);% remove the extra cell (if any)
	parameter   = str2double(reshape([parameter{:}],nchan+1,npts));
	EEGdata     = parameter(1:nchan,:);
else
	formatstring     = [repmat('%f\t',1,nchan),'%[^\n\r]'];
	fileID           = fopen(filename,'r');
	[table_data,~]   = textscan(fileID, formatstring, npts, 'ReturnOnError', true,'HeaderLines',headerendindx+1);
	fclose(fileID);
	EEGdata          = table_data(1:nchan);% remove the extra cell (if any)
	EEGdata          = [EEGdata{:}]';
end