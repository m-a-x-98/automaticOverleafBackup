# Automatic Overleaf backup
This program is used to automatically sync changes made in an Overleaf document to a GitHub repository. It uses the Overleaf built in Premium feature to link the document with GitHub and the program automatically pulls changes made to the Overleaf and pushes them to the GitHub. 


### Preliminary notes
Note: The setup requiers you to let the script run on a computer/server, however the script takes very little resources. 
Also note: This program has only been tested on Windows 11 and probably only works on Windows. 


### How it works
You can link an Overleaf document to a GitHub repository, however it does not automatically sync. This script solves that problem. By first pull the changes down to your computer from the Overleaf document and the pushing them to the GitHub. The setup script aims to make the process of setting up this automatic pulling and pushing easy. You only have to provide two links and potentially log into GitHub and Overleaf and that is it. 

### Prerequisits
A GitHub account 
A Professional Overleaf account (for example through your university)
Git bash installed - I used version 2.38.1 


### Setup
1. Create a new overleaf document or open an old one.
2. On the left tab, click "Integrations". 
3. Click GitHub, select your preferred settings and press "Create GitHub Repository". (A GitHub repository should now have appeared on your GitHub)
4. Click Git and copy the URL starting with: "https://git@git.overleaf.com/". You will need this later. 

5. Go to your GitHub and find the project you just created (see step 3).  
6. Under Code (green button) copy the URL. 

7. Download the Setup file and place it where you want to store the Overleaf copy. 


8. Run setup.sh (double click it) then follow the instructions. Note that to paste you cannot press CTRL+V, you have to right click and select paste.
9. If it says "Success all done! Press Enter to continue..." you can press enter to close the terminal and you are almost done. 
10. Lastly, on the very first backup from Overleaf you will get a pop up for a Overleaf Git password. Note this is not your normal Overleaf password. To obtain this go back to Integrations (step 2), click GIT and press "Generate token". Copy this token and past it into the pop up. The credential is now safely stored on your computer. 

11. You are now done. The script will now keep running until the final date. Note that you have to restart your computer after the final update date for the script to actually stop. 


### Possible pitfalls when setting up
1. Make sure that you only type inn the URLs DO NOT include "git clone" or anything else. 
2. Make sure the right Git credentials are stored on your computer. To check this, press the windows key and type "Credential Manager". In the window that pops up, select Windows Credentials and under "Generic Credentials" look for git:https://github.com. Click the arrow on the right to see more information. If the User name is not the same GitHub account you used to link Overleaf with GitHub, delete it, then try to run setup.sh again. Now a pop up should appear to log you into GitHub.


### Debugging
When the script runs a text file named debug_log.txt appears and gives runtime information. 
