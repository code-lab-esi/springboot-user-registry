package com.learm.first.services;

import java.io.BufferedReader;
import java.io.File;
import java.io.FileReader;
import java.io.FileWriter;
import java.io.PrintWriter;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.util.UUID;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Service;
@Service
public class Services {

	private static final Logger log = LoggerFactory.getLogger(Services.class);

 final String filePath  = "target/text.txt";

public String getUsers() {
	File file =new File(filePath) ;
	if (!file.exists()) return "no users regesterd yet" ;
	try (FileReader fr = new FileReader(new File(filePath) );  
		BufferedReader bf = new BufferedReader(fr)
			){
		String line  ;
		StringBuffer sb = new StringBuffer();


 while((line =bf.readLine() )!= null) {
	 if (line.trim().isEmpty()) continue ; 
		String[] parts = 	line.split(",",2)  ;
		if(parts.length >= 2 ) {
			sb.append(parts[1].replace("/", "").trim()).append("\n") ;
		}	 
		
	}
return sb.toString() ;
		
	}catch (Exception e) {
		log.error("Failed to read user file at {}", filePath, e);
		return "Error while reading users";			
		}
	
	
}
public synchronized String addUser(String user) {

	if (user == null || user.trim().isEmpty()) {
		return "user name can't be empty";
	}
	if (user.contains("\n") || user.contains("\r") || user.contains(",")) {
        return "Security Violation: Illegal characters detected.";
    }
	if (user.length() > 20) {
        return "Validation Error: Name too long.";
    }
	String formulaChars = "=+-@\t";
	for (char c : formulaChars.toCharArray()) {
		if (user.charAt(0) == c) {
			return "Security Violation: Name cannot start with formula characters.";
		}
	}
	UUID id = UUID.nameUUIDFromBytes(user.trim().getBytes());
	try
		(FileWriter fw = new FileWriter(filePath , true);
		PrintWriter pw = new PrintWriter(fw)) {
			if(!userExist(id)) {
				pw.print(id + "," + user +"\n" );
				pw.flush();
				return "Users added successfully" ;
			}else
				return "Welcome back " + user;

	}catch (Exception e) {
		log.error("Failed to write user '{}' to file {}", user, filePath, e);
		return "Error while saving user";
	}
}
boolean userExist(UUID U) {
	if ( U == null) {
		return false ;
	}else {
		Path securePath = Paths.get(filePath).normalize();
		try( FileReader fr = new FileReader(securePath.toFile());
			 BufferedReader bf = new BufferedReader(fr) ){
				 String line ;
				 while((line =bf.readLine() )!= null) {
					 
					 if(line.split(",",2)[0].equalsIgnoreCase( U.toString() )) { return  true; } 
					 
				 }
				 
		}catch (Exception e) {
			log.warn("Failed to read file {} while checking for duplicate UUID", filePath, e);
		}
	}
	
	return false ;
}

}
