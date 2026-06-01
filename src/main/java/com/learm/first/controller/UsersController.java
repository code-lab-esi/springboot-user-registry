package com.learm.first.controller;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RestController;

import com.learm.first.services.Services;
@RestController
public class UsersController {

	private static final Logger log = LoggerFactory.getLogger(UsersController.class);

final String dataPath = "target/text.txt" ;
final Services services ; 

public UsersController(Services services) {
this.services = services ;
}
	@GetMapping(path = "/getUsers")
	String getUsers()  {	
		return  services.getUsers();
	}
	@GetMapping("/addUser/{name}")
	String adduser(@PathVariable String name) {
		try{
		return services.addUser(name);
		}catch (Exception e) {
			log.error("Unexpected error adding user '{}'", name, e);
			return "Internal server error";
		}
	}
	
	
}
